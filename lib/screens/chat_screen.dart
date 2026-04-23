import 'package:flutter/material.dart';
import '../models/message.dart';
import '../services/agent_service.dart';
import '../widgets/message_bubble.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final AgentService _agent = AgentService();
  final List<Message> _messages = [
    Message(
      text: "Hi! I'm your AI agent. Ask me anything to get started.",
      isUser: false,
    ),
  ];
  bool _sending = false;

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() {
      _messages.add(Message(text: text, isUser: true));
      _sending = true;
      _controller.clear();
    });
    _scrollToBottom();
    final history = _messages.sublist(0, _messages.length - 1);

    final assistantMsg = Message(text: '', isUser: false);
    setState(() => _messages.add(assistantMsg));

    final buffer = StringBuffer();
    await for (final token
        in _agent.streamMessage(text, history: history)) {
      if (!mounted) return;
      buffer.write(token);
      final idx = _messages.indexOf(assistantMsg);
      if (idx != -1) {
        setState(() {
          _messages[idx] = Message(
            text: buffer.toString(),
            isUser: false,
            timestamp: assistantMsg.timestamp,
          );
        });
        _scrollToBottom();
      }
    }

    if (!mounted) return;
    if (buffer.isEmpty) {
      final idx = _messages.indexOf(assistantMsg);
      if (idx != -1) {
        setState(() {
          _messages[idx] = Message(
            text: '(empty response)',
            isUser: false,
            timestamp: assistantMsg.timestamp,
          );
        });
      }
    }
    setState(() => _sending = false);
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Agent'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: _messages.length,
                itemBuilder: (context, i) =>
                    MessageBubble(message: _messages[i]),
              ),
            ),
            if (_sending)
              const Padding(
                padding: EdgeInsets.all(8),
                child: LinearProgressIndicator(minHeight: 2),
              ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        decoration: const InputDecoration(
                          hintText: 'Type a message...',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: _sending ? null : _send,
                      icon: const Icon(Icons.send),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
