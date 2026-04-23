import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import '../models/message.dart';

class AgentService {
  /// Base URL for the chat API.
  /// - On web: empty string (same origin as the served Flutter web app).
  /// - On mobile/desktop: configurable via --dart-define=API_BASE_URL=...
  static String get _baseUrl {
    if (kIsWeb) return '';
    return const String.fromEnvironment('API_BASE_URL', defaultValue: '');
  }

  Future<String> sendMessage(String input, {List<Message>? history}) async {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return 'Please type a message.';

    final convo = <Map<String, String>>[];
    if (history != null) {
      for (final m in history) {
        convo.add({
          'role': m.isUser ? 'user' : 'assistant',
          'content': m.text,
        });
      }
    }
    convo.add({'role': 'user', 'content': trimmed});

    final uri = Uri.parse('$_baseUrl/api/chat');
    try {
      final res = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'messages': convo}),
          )
          .timeout(const Duration(seconds: 60));

      if (res.statusCode != 200) {
        return 'Error ${res.statusCode}: ${res.body}';
      }
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      return (data['reply'] as String?)?.trim().isNotEmpty == true
          ? data['reply'] as String
          : '(empty response)';
    } catch (e) {
      return 'Network error: $e';
    }
  }
}
