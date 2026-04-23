import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/conversation.dart';

class ChatHistoryService {
  static const _key = 'conversations_v2';

  Future<List<Conversation>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      final convos = list
          .map((e) => Conversation.fromJson(e as Map<String, dynamic>))
          .toList();
      convos.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return convos;
    } catch (_) {
      return [];
    }
  }

  Future<void> saveAll(List<Conversation> conversations) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded =
        jsonEncode(conversations.map((c) => c.toJson()).toList());
    await prefs.setString(_key, encoded);
  }

  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
