import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import '../models/message.dart';

class AgentService {
  static String get _baseUrl {
    if (kIsWeb) return '';
    return const String.fromEnvironment('API_BASE_URL', defaultValue: '');
  }

  List<Map<String, String>> _toPayload(String input, List<Message>? history) {
    final convo = <Map<String, String>>[];
    if (history != null) {
      for (final m in history) {
        convo.add({
          'role': m.isUser ? 'user' : 'assistant',
          'content': m.text,
        });
      }
    }
    convo.add({'role': 'user', 'content': input});
    return convo;
  }

  /// Non-streaming fallback.
  Future<String> sendMessage(String input, {List<Message>? history}) async {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return 'Please type a message.';
    final uri = Uri.parse('$_baseUrl/api/chat');
    try {
      final res = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'messages': _toPayload(trimmed, history)}),
          )
          .timeout(const Duration(seconds: 60));
      if (res.statusCode != 200) return 'Error ${res.statusCode}: ${res.body}';
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      return (data['reply'] as String?) ?? '(empty response)';
    } catch (e) {
      return 'Network error: $e';
    }
  }

  /// Streams reply tokens from the backend as they are generated.
  Stream<String> streamMessage(String input, {List<Message>? history}) async* {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      yield 'Please type a message.';
      return;
    }
    final uri = Uri.parse('$_baseUrl/api/chat/stream');
    final client = http.Client();
    try {
      final req = http.Request('POST', uri)
        ..headers['Content-Type'] = 'application/json'
        ..body = jsonEncode({'messages': _toPayload(trimmed, history)});
      final res = await client.send(req);
      if (res.statusCode != 200) {
        final body = await res.stream.bytesToString();
        yield 'Error ${res.statusCode}: $body';
        return;
      }
      await for (final chunk
          in res.stream.transform(const Utf8Decoder(allowMalformed: true))) {
        if (chunk.isNotEmpty) yield chunk;
      }
    } catch (e) {
      yield '\n[network error: $e]';
    } finally {
      client.close();
    }
  }
}
