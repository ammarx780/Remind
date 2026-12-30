import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../core/services/user_stats_service.dart';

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
// ActivitySession model
// ─────────────────────────────────────────────────────────────────────────────

class ActivitySession {
  final String id;
  final String type; // breathing, journaling, resilience, dass21
  final DateTime timestamp;
  final Duration duration;
  final int? explicitMoodDelta; // -2 to +2
  final bool isPassiveCorrelation;

  ActivitySession({
    required this.id,
    required this.type,
    required this.timestamp,
    required this.duration,
    this.explicitMoodDelta,
    this.isPassiveCorrelation = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'timestamp': timestamp.toIso8601String(),
        'durationMs': duration.inMilliseconds,
        'explicitMoodDelta': explicitMoodDelta,
        'isPassiveCorrelation': isPassiveCorrelation,
      };

  factory ActivitySession.fromJson(Map<String, dynamic> json) =>
      ActivitySession(
        id: json['id']?.toString() ?? '',
        type: json['type']?.toString() ?? '',
        timestamp: DateTime.parse(json['timestamp'] as String),
        duration: Duration(milliseconds: (json['durationMs'] as num).toInt()),
        explicitMoodDelta: json['explicitMoodDelta'] as int?,
        isPassiveCorrelation: json['isPassiveCorrelation'] as bool? ?? false,
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// AnalyticsService
// ─────────────────────────────────────────────────────────────────────────────

class AnalyticsService {
  // SharedPreferences keys (anonymous / offline fallback)
  static const _kSessionsKey    = 'activity_sessions';
  static const _kCooldownKey    = 'last_dass21_completion_date';
  static const _secureStorage = FlutterSecureStorage();

  // ═══════════════════════════════════════════════════════════════════════════
  // SESSION TRACKING
  // ═══════════════════════════════════════════════════════════════════════════

  static Future<void> logSession(ActivitySession session) async {
    if (_isLoggedIn && _uid != null) {
      await _dbRef('users/$_uid/activitySessions').push().set(session.toJson());
    } else {
      final data = await _secureStorage.read(key: _kSessionsKey);
      final List<dynamic> currentList = data != null ? jsonDecode(data) : [];
      final sessions = currentList.map((e) => e.toString()).toList();
      sessions.add(jsonEncode(session.toJson()));
      await _secureStorage.write(key: _kSessionsKey, value: jsonEncode(sessions));
    }
    UserStatsService.instance.refresh();
  }

  static Future<List<ActivitySession>> getSessions() async {
    if (_isLoggedIn && _uid != null) {
      try {
        final snap = await _dbRef('users/$_uid/activitySessions').get();
        if (!snap.exists || snap.value == null) return [];
        final raw = Map<dynamic, dynamic>.from(snap.value as Map);
        return raw.values
            .map((v) =>
                ActivitySession.fromJson(Map<String, dynamic>.from(v as Map)))
            .toList()
          ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
      } catch (_) {
        return [];
      }
    }
    final data = await _secureStorage.read(key: _kSessionsKey);
    final List<dynamic> currentList = data != null ? jsonDecode(data) : [];
    final sessions = currentList.map((e) => e.toString()).toList();
    return sessions
        .map((s) => ActivitySession.fromJson(
            jsonDecode(s) as Map<String, dynamic>))
        .toList();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // DASS-21 COOLDOWN
  // ═══════════════════════════════════════════════════════════════════════════

  static Future<void> saveDassCooldown(DateTime date) async {
    final iso = date.toIso8601String();
    if (_isLoggedIn && _uid != null) {
      await _dbRef('users/$_uid/dassCooldownDate').set(iso);
    } else {
      await _secureStorage.write(key: _kCooldownKey, value: iso);
    }
  }

  static Future<String?> getDassCooldownDate() async {
    if (_isLoggedIn && _uid != null) {
      try {
        final snap = await _dbRef('users/$_uid/dassCooldownDate').get();
        return snap.value?.toString();
      } catch (_) {}
    }
    return await _secureStorage.read(key: _kCooldownKey);
  }

  static Future<bool> isAssessmentLocked() async {
    final dateStr = await getDassCooldownDate();
    if (dateStr == null) return false;
    final lastDate = DateTime.parse(dateStr);
    return DateTime.now().difference(lastDate).inDays < 7;
  }

  static Future<int> getAssessmentCooldownDays() async {
    final dateStr = await getDassCooldownDate();
    if (dateStr == null) return 0;
    final lastDate = DateTime.parse(dateStr);
    final daysSince = DateTime.now().difference(lastDate).inDays;
    if (daysSince >= 7) return 0;
    return 7 - daysSince;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // MIGRATION  (local SharedPreferences → Firebase on first login)
  // ═══════════════════════════════════════════════════════════════════════════

  static Future<void> migrateLocalDataToFirebase() async {
    if (!_isLoggedIn || _uid == null) return;

    // ── Activity sessions ────────────────────────────────────────────────────
    final sessionData = await _secureStorage.read(key: _kSessionsKey);
    final List<dynamic> localSessionsRaw = sessionData != null ? jsonDecode(sessionData) : [];
    final localSessions = localSessionsRaw.map((e) => e.toString()).toList();
    if (localSessions.isNotEmpty) {
      final ref = _dbRef('users/$_uid/activitySessions');
      for (final raw in localSessions) {
        try {
          final json = jsonDecode(raw) as Map<String, dynamic>;
          await ref.push().set(json);
        } catch (_) {}
      }
      await _secureStorage.delete(key: _kSessionsKey);
    }

    // ── DASS cooldown ────────────────────────────────────────────────────────
    final localCooldown = await _secureStorage.read(key: _kCooldownKey);
    if (localCooldown != null) {
      // Only migrate if Firebase doesn't already have a value
      final snap = await _dbRef('users/$_uid/dassCooldownDate').get();
      if (!snap.exists) {
        await _dbRef('users/$_uid/dassCooldownDate').set(localCooldown);
      }
      await _secureStorage.delete(key: _kCooldownKey);
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // INSIGHT
  // ═══════════════════════════════════════════════════════════════════════════

  static Future<String> getTopReliever() async {
    final sessions = await getSessions();
    if (sessions.isEmpty) return 'Keep tracking to find your top reliever!';

    final Map<String, int> scores = {};
    for (final s in sessions) {
      if (s.explicitMoodDelta != null && s.explicitMoodDelta! > 0) {
        scores[s.type] = (scores[s.type] ?? 0) + s.explicitMoodDelta!;
      }
    }

    if (scores.isEmpty) return 'Keep tracking to find out!';

    String topType = scores.keys.first;
    int maxScore = scores[topType]!;
    for (final e in scores.entries) {
      if (e.value > maxScore) {
        maxScore = e.value;
        topType = e.key;
      }
    }
    topType = topType[0].toUpperCase() + topType.substring(1);
    return '$topType consistency';
  }
}
