import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// ─────────────────────────────────────────────
// Model
// ─────────────────────────────────────────────

class DoodleRecord {
  final String id;
  final int timestamp;
  final String data; // JSON-encoded List of point maps
  final bool isDeleted;

  const DoodleRecord({
    required this.id,
    required this.timestamp,
    required this.data,
    this.isDeleted = false,
  });

  DoodleRecord copyWith({bool? isDeleted}) => DoodleRecord(
    id: id,
    timestamp: timestamp,
    data: data,
    isDeleted: isDeleted ?? this.isDeleted,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'timestamp': timestamp,
    'data': data,
    'isDeleted': isDeleted,
  };

  factory DoodleRecord.fromMap(String id, Map<String, dynamic> map) =>
      DoodleRecord(
        id: id,
        timestamp: (map['timestamp'] as int?) ?? 0,
        data: (map['data'] as String?) ?? '[]',
        isDeleted: (map['isDeleted'] as bool?) ?? false,
      );
}

// ─────────────────────────────────────────────
// Service
// ─────────────────────────────────────────────

class DoodleStorageService {
  static const _localKey = 'local_doodles';
  static const _maxLocalDoodles = 50;
  static const _secureStorage = FlutterSecureStorage();

  static final _db = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL:
        const String.fromEnvironment('FIREBASE_DATABASE_URL'),
  );

  static User? get _user => FirebaseAuth.instance.currentUser;
  static bool get isAnonymous => _user == null || (_user?.isAnonymous ?? true);

  // ── Save ──────────────────────────────────
  static Future<String?> saveDoodle(String encodedPoints) async {
    try {
      if (isAnonymous) {
        return await _saveLocally(encodedPoints);
      } else {
        return await _saveToFirebase(encodedPoints);
      }
    } catch (e) {
      return null;
    }
  }

  static Future<String> _saveLocally(String encodedPoints) async {
    final raw = await _secureStorage.read(key: _localKey);
    final List<dynamic> list = raw != null ? jsonDecode(raw) : [];

    final id = DateTime.now().millisecondsSinceEpoch.toString();
    list.add({
      'id': id,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
      'data': encodedPoints,
      'isDeleted': false,
    });

    // Prune oldest if over limit
    while (list.length > _maxLocalDoodles) {
      list.removeAt(0);
    }

    await _secureStorage.write(key: _localKey, value: jsonEncode(list));
    return id;
  }

  static Future<String> _saveToFirebase(String encodedPoints) async {
    final uid = _user!.uid;
    final ref = _db.ref().child('users/$uid/doodles').push();
    await ref.set({
      'timestamp': ServerValue.timestamp,
      'data': encodedPoints,
      'isDeleted': false,
    });
    return ref.key ?? '';
  }

  // ── Load all ──────────────────────────────
  static Future<List<DoodleRecord>> loadAllDoodles() async {
    try {
      if (isAnonymous) {
        return await _loadLocally();
      } else {
        return await _loadFromFirebase();
      }
    } catch (e) {
      return [];
    }
  }

  static Future<List<DoodleRecord>> _loadLocally() async {
    final raw = await _secureStorage.read(key: _localKey);
    if (raw == null) return [];
    final List<dynamic> list = jsonDecode(raw);
    return list
        .map(
          (m) => DoodleRecord.fromMap(
            m['id'] as String,
            Map<String, dynamic>.from(m as Map),
          ),
        )
        .toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
  }

  static Future<List<DoodleRecord>> _loadFromFirebase() async {
    final uid = _user!.uid;
    final snapshot = await _db.ref().child('users/$uid/doodles').get();
    if (!snapshot.exists) return [];

    final List<DoodleRecord> records = [];
    final map = Map<String, dynamic>.from(snapshot.value as Map);
    map.forEach((key, value) {
      final m = Map<String, dynamic>.from(value as Map);
      records.add(DoodleRecord.fromMap(key, m));
    });
    records.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return records;
  }

  // ── Soft delete ───────────────────────────
  static Future<void> deleteDoodle(String id) async {
    if (isAnonymous) {
      await _updateLocalFlag(id, isDeleted: true);
    } else {
      final uid = _user!.uid;
      await _db.ref().child('users/$uid/doodles/$id/isDeleted').set(true);
    }
  }

  // ── Restore ───────────────────────────────
  static Future<void> restoreDoodle(String id) async {
    if (isAnonymous) {
      await _updateLocalFlag(id, isDeleted: false);
    } else {
      final uid = _user!.uid;
      await _db.ref().child('users/$uid/doodles/$id/isDeleted').set(false);
    }
  }

  // ── Hard delete ───────────────────────────
  static Future<void> permanentlyDeleteDoodle(String id) async {
    if (isAnonymous) {
      final raw = await _secureStorage.read(key: _localKey);
      if (raw == null) return;
      final List<dynamic> list = jsonDecode(raw);
      list.removeWhere((m) => m['id'] == id);
      await _secureStorage.write(key: _localKey, value: jsonEncode(list));
    } else {
      final uid = _user!.uid;
      await _db.ref().child('users/$uid/doodles/$id').remove();
    }
  }

  // ── Update existing doodle (re-save edited) ─
  static Future<void> updateDoodle(String id, String encodedPoints) async {
    if (isAnonymous) {
      final raw = await _secureStorage.read(key: _localKey);
      if (raw == null) return;
      final List<dynamic> list = jsonDecode(raw);
      for (final m in list) {
        if (m['id'] == id) {
          m['data'] = encodedPoints;
          m['timestamp'] = DateTime.now().millisecondsSinceEpoch;
        }
      }
      await _secureStorage.write(key: _localKey, value: jsonEncode(list));
    } else {
      final uid = _user!.uid;
      await _db.ref().child('users/$uid/doodles/$id').update({
        'data': encodedPoints,
        'timestamp': ServerValue.timestamp,
      });
    }
  }

  // ── Helper: update local isDeleted flag //
  static Future<void> _updateLocalFlag(
    String id, {
    required bool isDeleted,
  }) async {
    final raw = await _secureStorage.read(key: _localKey);
    if (raw == null) return;
    final List<dynamic> list = jsonDecode(raw);
    for (final m in list) {
      if (m['id'] == id) m['isDeleted'] = isDeleted;
    }
    await _secureStorage.write(key: _localKey, value: jsonEncode(list));
  }
}
