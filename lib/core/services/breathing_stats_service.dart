import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Firebase helper
// ─────────────────────────────────────────────────────────────────────────────

const _kDbUrl =
    const String.fromEnvironment('FIREBASE_DATABASE_URL');

DatabaseReference _dbRef(String path) =>
    FirebaseDatabase.instanceFor(
      app: FirebaseDatabase.instance.app,
      databaseURL: _kDbUrl,
    ).ref(path);

bool get _isLoggedIn {
  final u = FirebaseAuth.instance.currentUser;
  return u != null && !u.isAnonymous;
}

String? get _uid => FirebaseAuth.instance.currentUser?.uid;

// ─────────────────────────────────────────────────────────────────────────────
// BreathingStatsService
// ─────────────────────────────────────────────────────────────────────────────

class BreathingStatsService {
  static const String _key = 'breathing_stats';
  static const _secureStorage = FlutterSecureStorage();

  /// Save one breathing session.
  /// Logged-in users → Firebase; anonymous users → SharedPreferences.
  static Future<void> saveSession({
    required String exerciseId,
    required int durationSeconds,
    required String mood,
  }) async {
    final sessionData = {
      'exerciseId': exerciseId,
      'durationSeconds': durationSeconds,
      'mood': mood,
      'timestamp': DateTime.now().toIso8601String(),
    };

    if (_isLoggedIn && _uid != null) {
      await _dbRef('users/$_uid/breathingSessions').push().set(sessionData);
    } else {
      final data = await _secureStorage.read(key: _key);
      final List<dynamic> currentList = data != null ? jsonDecode(data) : [];
      final current = currentList.map((e) => e.toString()).toList();
      current.add(jsonEncode(sessionData));
      await _secureStorage.write(key: _key, value: jsonEncode(current));
    }
  }

  /// Migrate any locally-saved sessions to Firebase on first login.
  static Future<void> migrateLocalDataToFirebase() async {
    if (!_isLoggedIn || _uid == null) return;
    final data = await _secureStorage.read(key: _key);
    final List<dynamic> currentList = data != null ? jsonDecode(data) : [];
    final local = currentList.map((e) => e.toString()).toList();
    if (local.isEmpty) return;
    final ref = _dbRef('users/$_uid/breathingSessions');
    for (final raw in local) {
      try {
        await ref.push().set(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {}
    }
    await _secureStorage.delete(key: _key);
  }
}
