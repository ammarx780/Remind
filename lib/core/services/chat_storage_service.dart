import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/chat_models.dart';

class ChatStorageService {
  final _secureStorage = const FlutterSecureStorage();
  static const String _localKey = 'remind_local_chats';

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseDatabase _db = FirebaseDatabase.instanceFor(
    app: FirebaseDatabase.instance.app,
    databaseURL: const String.fromEnvironment('FIREBASE_DATABASE_URL'),
  );

  bool get _isLoggedIn => _auth.currentUser != null && !_auth.currentUser!.isAnonymous;
  String? get _uid => _auth.currentUser?.uid;

  // ─── SAVE CHAT ───
  Future<void> saveChat(ChatHistoryItem chat) async {
    if (_isLoggedIn) {
      await _saveToCloud(chat);
    } else {
      await _saveToLocal(chat);
    }
  }

  // ─── FETCH ALL CHATS ───
  Future<List<ChatHistoryItem>> getAllChats() async {
    if (_isLoggedIn) {
      return await _fetchFromCloud();
    } else {
      return await _fetchFromLocal();
    }
  }

  // ─── DELETE CHAT ───
  Future<void> deleteChat(String chatId) async {
    if (_isLoggedIn) {
      await _db.ref('users/$_uid/chats/$chatId').remove();
    } else {
      final chats = await _fetchFromLocal();
      chats.removeWhere((c) => c.id == chatId);
      await _persistLocal(chats);
    }
  }

  // ─── PRIVATE HELPERS (LOCAL) ───
  Future<void> _saveToLocal(ChatHistoryItem chat) async {
    final chats = await _fetchFromLocal();
    final index = chats.indexWhere((c) => c.id == chat.id);
    if (index != -1) {
      chats[index] = chat;
    } else {
      chats.insert(0, chat);
    }
    await _persistLocal(chats);
  }

  Future<void> _persistLocal(List<ChatHistoryItem> chats) async {
    final jsonList = chats.map((c) => _chatToJson(c)).toList();
    await _secureStorage.write(key: _localKey, value: jsonEncode(jsonList));
  }

  Future<List<ChatHistoryItem>> _fetchFromLocal() async {
    final data = await _secureStorage.read(key: _localKey);
    if (data == null) return [];
    final List<dynamic> jsonList = jsonDecode(data);
    return jsonList.map((j) => _jsonToChat(j)).toList();
  }

  // ─── PRIVATE HELPERS (CLOUD) ───
  Future<void> _saveToCloud(ChatHistoryItem chat) async {
    await _db.ref('users/$_uid/chats/${chat.id}').set(_chatToJson(chat));
  }

  Future<List<ChatHistoryItem>> _fetchFromCloud() async {
    final snapshot = await _db.ref('users/$_uid/chats').get();
    if (!snapshot.exists) return [];
    
    final Map<dynamic, dynamic> data = snapshot.value as Map;
    final List<ChatHistoryItem> chats = [];
    data.forEach((key, value) {
      chats.add(_jsonToChat(Map<String, dynamic>.from(value)));
    });
    // Sort by time (simplified - actual logic would need timestamp)
    return chats;
  }

  // ─── MAPPING ───
  Map<String, dynamic> _chatToJson(ChatHistoryItem chat) {
    return {
      'id': chat.id,
      'title': chat.title,
      'time': chat.time,
      'isDarkMode': chat.isDarkMode,
      'messages': chat.messages.map((m) => {
        'id': m.id,
        'text': m.text,
        'isUser': m.isUser,
        'time': m.time,
      }).toList(),
    };
  }

  ChatHistoryItem _jsonToChat(Map<String, dynamic> json) {
    return ChatHistoryItem(
      id: json['id'],
      title: json['title'],
      time: json['time'],
      isDarkMode: json['isDarkMode'] ?? false,
      messages: (json['messages'] as List).map((m) => ChatMessage(
        id: m['id'],
        text: m['text'],
        isUser: m['isUser'],
        time: m['time'],
      )).toList(),
    );
  }
}
