import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/chat_models.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Firebase helpers
// ─────────────────────────────────────────────────────────────────────────────

const _kDbUrl =
    const String.fromEnvironment('FIREBASE_DATABASE_URL');

DatabaseReference _dbRef(String path) => FirebaseDatabase.instanceFor(
  app: FirebaseDatabase.instance.app,
  databaseURL: _kDbUrl,
).ref(path);

// ─────────────────────────────────────────────────────────────────────────────
// UserStatsService
// ─────────────────────────────────────────────────────────────────────────────

class UserStatsService extends ChangeNotifier {
  static final UserStatsService instance = UserStatsService._();
  UserStatsService._();

  final _secureStorage = const FlutterSecureStorage();

  // ── SharedPreferences keys (anonymous / offline fallback) ──────────────────
  static const _kMoodKey = 'mood_logs';
  static const _kDassKey = 'dass_results';
  static const _kJournalKey = 'journal_logs';
  static const _kUseCardModeKey = 'use_card_mode';

  // ── Undo state ─────────────────────────────────────────────────────────────
  String? _lastMoodFirebaseKey;
  bool _lastMoodWasLocal = false;

  // ── Auth helpers ───────────────────────────────────────────────────────────
  bool get _isLoggedIn {
    final u = FirebaseAuth.instance.currentUser;
    return u != null && !u.isAnonymous;
  }

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  // ═══════════════════════════════════════════════════════════════════════════
  // MOOD LOGGING
  // ═══════════════════════════════════════════════════════════════════════════

  Future<void> logMood(double value, String label) async {
    final entry = {
      'value': value,
      'label': label,
      'timestamp': DateTime.now().toIso8601String(),
    };

    if (_isLoggedIn && _uid != null) {
      final newRef = _dbRef('users/$_uid/moodLogs').push();
      _lastMoodFirebaseKey = newRef.key;
      _lastMoodWasLocal = false;
      await newRef.set(entry);
    } else {
      final data = await _secureStorage.read(key: _kMoodKey);
      final List<dynamic> currentList = data != null ? jsonDecode(data) : [];
      final logs = currentList.map((e) => e.toString()).toList();
      logs.add(jsonEncode(entry));
      await _secureStorage.write(key: _kMoodKey, value: jsonEncode(logs));
      _lastMoodWasLocal = true;
      _lastMoodFirebaseKey = null;
    }
    refresh();
  }

  Future<void> undoLastMood() async {
    if (_isLoggedIn && _uid != null && _lastMoodFirebaseKey != null) {
      try {
        await _dbRef('users/$_uid/moodLogs/$_lastMoodFirebaseKey').remove();
        _lastMoodFirebaseKey = null;
      } catch (_) {}
    } else if (_lastMoodWasLocal) {
      final data = await _secureStorage.read(key: _kMoodKey);
      if (data != null) {
        final List<dynamic> currentList = jsonDecode(data);
        if (currentList.isNotEmpty) {
          currentList.removeLast();
          await _secureStorage.write(
            key: _kMoodKey,
            value: jsonEncode(currentList),
          );
        }
      }
      _lastMoodWasLocal = false;
    }
    refresh();
  }

  Future<List<Map<String, dynamic>>> getMoodLogs() async {
    if (_isLoggedIn && _uid != null) {
      return _fetchListFromFirebase('users/$_uid/moodLogs');
    }
    return _fetchListFromPrefs(_kMoodKey);
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // DASS-21 RESULTS
  // ═══════════════════════════════════════════════════════════════════════════

  Future<void> saveDassResult(Map<String, dynamic> result) async {
    result['timestamp'] = DateTime.now().toIso8601String();

    if (_isLoggedIn && _uid != null) {
      await _dbRef('users/$_uid/dassResults').push().set(result);
    } else {
      final data = await _secureStorage.read(key: _kDassKey);
      final List<dynamic> currentList = data != null ? jsonDecode(data) : [];
      final results = currentList.map((e) => e.toString()).toList();
      results.add(jsonEncode(result));
      await _secureStorage.write(key: _kDassKey, value: jsonEncode(results));
    }
    refresh();
  }

  Future<List<Map<String, dynamic>>> getDassResults() async {
    if (_isLoggedIn && _uid != null) {
      return _fetchListFromFirebase('users/$_uid/dassResults');
    }
    return _fetchListFromPrefs(_kDassKey);
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // JOURNAL COUNT
  // ═══════════════════════════════════════════════════════════════════════════

  Future<void> incrementJournalCount() async {
    if (_isLoggedIn && _uid != null) {
      final ref = _dbRef('users/$_uid/journalCount');
      final snap = await ref.get();
      final current = (snap.value as int?) ?? 0;
      await ref.set(current + 1);
    } else {
      final strCount = await _secureStorage.read(key: _kJournalKey);
      final count = int.tryParse(strCount ?? '0') ?? 0;
      await _secureStorage.write(
        key: _kJournalKey,
        value: (count + 1).toString(),
      );
    }
    refresh();
  }

  Future<int> getJournalCount() async {
    if (_isLoggedIn && _uid != null) {
      final snap = await _dbRef('users/$_uid/journalCount').get();
      return (snap.value as int?) ?? 0;
    }
    final strCount = await _secureStorage.read(key: _kJournalKey);
    return int.tryParse(strCount ?? '0') ?? 0;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // MIGRATION  (local SharedPreferences → Firebase on first login)
  // ═══════════════════════════════════════════════════════════════════════════

  Future<void> migrateLocalDataToFirebase() async {
    if (!_isLoggedIn || _uid == null) return;

    // ── Mood logs ────────────────────────────────────────────────────────────
    final moodData = await _secureStorage.read(key: _kMoodKey);
    final List<dynamic> localMoodsRaw =
        moodData != null ? jsonDecode(moodData) : [];
    final localMoods = localMoodsRaw.map((e) => e.toString()).toList();
    if (localMoods.isNotEmpty) {
      final moodRef = _dbRef('users/$_uid/moodLogs');
      for (final raw in localMoods) {
        try {
          final entry = jsonDecode(raw) as Map<String, dynamic>;
          await moodRef.push().set(entry);
        } catch (_) {}
      }
      await _secureStorage.delete(key: _kMoodKey);
    }

    // ── DASS results ─────────────────────────────────────────────────────────
    final dassData = await _secureStorage.read(key: _kDassKey);
    final List<dynamic> localDassRaw =
        dassData != null ? jsonDecode(dassData) : [];
    final localDass = localDassRaw.map((e) => e.toString()).toList();
    if (localDass.isNotEmpty) {
      final dassRef = _dbRef('users/$_uid/dassResults');
      for (final raw in localDass) {
        try {
          final entry = jsonDecode(raw) as Map<String, dynamic>;
          await dassRef.push().set(entry);
        } catch (_) {}
      }
      await _secureStorage.delete(key: _kDassKey);
    }

    // ── Journal count ────────────────────────────────────────────────────────
    final strCount = await _secureStorage.read(key: _kJournalKey);
    final localCount = int.tryParse(strCount ?? '0') ?? 0;
    if (localCount > 0) {
      final ref = _dbRef('users/$_uid/journalCount');
      final snap = await ref.get();
      final cloudCount = (snap.value as int?) ?? 0;
      if (localCount > cloudCount) {
        await ref.set(localCount);
      }
      await _secureStorage.delete(key: _kJournalKey);
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // PRIVATE HELPERS
  // ═══════════════════════════════════════════════════════════════════════════

  Future<List<Map<String, dynamic>>> _fetchListFromFirebase(String path) async {
    try {
      final snap = await _dbRef(path).get();
      if (!snap.exists || snap.value == null) return [];
      final raw = Map<dynamic, dynamic>.from(snap.value as Map);
      final list =
          raw.values.map((v) => Map<String, dynamic>.from(v as Map)).toList();
      // Sort ascending by timestamp so callers get chronological order
      list.sort((a, b) {
        final ta = a['timestamp']?.toString() ?? '';
        final tb = b['timestamp']?.toString() ?? '';
        return ta.compareTo(tb);
      });
      return list;
    } catch (_) {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> _fetchListFromPrefs(String key) async {
    final data = await _secureStorage.read(key: key);
    final List<dynamic> currentList = data != null ? jsonDecode(data) : [];
    final logs = currentList.map((e) => e.toString()).toList();
    return logs.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // CHAT STATE  (managed by ChatStorageService; stored here for UI)
  // ═══════════════════════════════════════════════════════════════════════════

  int _currentTab = 0;
  int get currentTab => _currentTab;

  bool _isChatPrivateMode = false;
  bool get isChatPrivateMode => _isChatPrivateMode;

  String? _pendingAction;
  String? get pendingAction => _pendingAction;

  List<ChatHistoryItem> _chatHistory = [];
  List<ChatHistoryItem> get chatHistory => _chatHistory;

  String? _currentChatId;
  String? get currentChatId => _currentChatId;

  List<ChatMessage> _currentMessages = [];
  List<ChatMessage> get currentMessages => _currentMessages;

  void updateChatState({
    List<ChatHistoryItem>? history,
    String? chatId,
    List<ChatMessage>? messages,
    bool clearChatId = false,
  }) {
    if (history != null) _chatHistory = history;
    if (clearChatId) {
      _currentChatId = null;
    } else if (chatId != null) {
      _currentChatId = chatId;
    }
    if (messages != null) _currentMessages = messages;
    notifyListeners();
  }

  void switchTab(int index, {String? action}) {
    _currentTab = index;
    _pendingAction = action;
    notifyListeners();
  }

  void consumeAction() => _pendingAction = null;

  void setChatPrivateMode(bool isPrivate) {
    if (_isChatPrivateMode != isPrivate) {
      _isChatPrivateMode = isPrivate;
      notifyListeners();
    }
  }

  void refresh() => notifyListeners();

  void startNewChat() => updateChatState(clearChatId: true, messages: []);

  void loadChat(ChatHistoryItem chat) {
    setChatPrivateMode(chat.isDarkMode);
    updateChatState(chatId: chat.id, messages: List.from(chat.messages));
  }

  void deleteChatState(String chatId) {
    final updated = List<ChatHistoryItem>.from(_chatHistory)
      ..removeWhere((e) => e.id == chatId);
    if (_currentChatId == chatId) {
      updateChatState(history: updated, clearChatId: true, messages: []);
    } else {
      updateChatState(history: updated);
    }
  }

  void clearAllState() {
    _chatHistory = [];
    _currentChatId = null;
    _currentMessages = [];
    _isChatPrivateMode = false;
    _currentTab = 0;
    _pendingAction = null;
    notifyListeners();
  }

  Future<void> clearAllLocalData() async {
    final allData = await _secureStorage.readAll();
    final keysToKeep = [
      'notif_mood_reminder',
      'notif_breathing',
      'notif_mood_hour',
      'notif_mood_min',
      'notif_breath_hour',
      'notif_breath_min',
      'use_card_mode',
      'has_seen_onboarding',
    ];
    
    // Save the values we want to keep
    final preservedData = <String, String>{};
    for (final key in keysToKeep) {
      if (allData.containsKey(key)) {
        preservedData[key] = allData[key]!;
      }
    }
    
    // Wipe everything to securely clear anonymous/local data
    await _secureStorage.deleteAll();
    
    // Restore the settings
    for (final entry in preservedData.entries) {
      await _secureStorage.write(key: entry.key, value: entry.value);
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // APP PREFERENCES
  // ═══════════════════════════════════════════════════════════════════════════

  Future<bool> getUseCardMode() async {
    final val = await _secureStorage.read(key: _kUseCardModeKey);
    return val == 'true';
  }

  Future<void> setUseCardMode(bool value) async {
    await _secureStorage.write(key: _kUseCardModeKey, value: value.toString());
  }
}
