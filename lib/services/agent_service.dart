import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import '../models/message.dart';

/// Handle returned by [AgentService.streamMessage] so callers can cancel.
class StreamHandle {
  final Stream<String> stream;
  final void Function() cancel;
  StreamHandle(this.stream, this.cancel);
}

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

  /// Streams reply tokens from the backend. Returns a [StreamHandle] whose
  /// [StreamHandle.cancel] aborts the in-flight HTTP request.
  StreamHandle streamMessage(String input, {List<Message>? history}) {
    final controller = StreamController<String>();
    final client = http.Client();
    var cancelled = false;

    void cancel() {
      if (cancelled) return;
      cancelled = true;
      client.close();
    }

    Future<void> run() async {
      final trimmed = input.trim();
      if (trimmed.isEmpty) {
        controller.add('Please type a message.');
        await controller.close();
        return;
      }
      final uri = Uri.parse('$_baseUrl/api/chat/stream');
      try {
        final req = http.Request('POST', uri)
          ..headers['Content-Type'] = 'application/json'
          ..body = jsonEncode({'messages': _toPayload(trimmed, history)});
        final res = await client.send(req);
        if (res.statusCode != 200) {
          final body = await res.stream.bytesToString();
          if (!cancelled) controller.add('Error ${res.statusCode}: $body');
        } else {
          await for (final chunk in res.stream
              .transform(const Utf8Decoder(allowMalformed: true))) {
            if (cancelled) break;
            if (chunk.isNotEmpty) controller.add(chunk);
          }
        }
      } catch (e) {
        if (!cancelled) controller.add('\n[network error: $e]');
      } finally {
        client.close();
        await controller.close();
      }
    }

    run();
    return StreamHandle(controller.stream, cancel);
  }
}
