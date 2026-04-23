import 'dart:async';

class AgentService {
  Future<String> sendMessage(String input) async {
    await Future.delayed(const Duration(milliseconds: 600));
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return "Please type a message.";
    }
    if (trimmed.toLowerCase().contains('hello') ||
        trimmed.toLowerCase().contains('hi')) {
      return "Hello! I'm your AI agent. How can I help you today?";
    }
    return "You said: \"$trimmed\". This is a placeholder response — connect a real model to make me smarter!";
  }
}
