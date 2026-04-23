import 'dart:math';
import 'package:flutter/material.dart';
import '../models/conversation.dart';
import '../models/message.dart';
import '../services/agent_service.dart';
import '../services/chat_history_service.dart';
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
  final ChatHistoryService _store = ChatHistoryService();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  List<Conversation> _conversations = [];
  Conversation? _current;
  bool _sending = false;
  bool _loading = true;
  StreamHandle? _activeStream;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  String _newId() {
    final r = Random();
    return '${DateTime.now().millisecondsSinceEpoch}-${r.nextInt(0x7fffffff).toRadixString(16)}';
  }

  Conversation _createNew() => Conversation(
        id: _newId(),
        title: 'New chat',
        messages: [
          Message(
            text:
                "Hi! I'm your AI agent. Ask me anything to get started.",
            isUser: false,
          ),
        ],
      );

  Future<void> _bootstrap() async {
    final loaded = await _store.loadAll();
    if (!mounted) return;
    setState(() {
      _conversations = loaded;
      if (_conversations.isEmpty) {
        final c = _createNew();
        _conversations = [c];
        _current = c;
      } else {
        _current = _conversations.first;
      }
      _loading = false;
    });
    _scrollToBottom();
    await _persist();
  }

  Future<void> _persist() async {
    await _store.saveAll(_conversations);
  }

  void _selectConversation(Conversation c) {
    if (_current?.id == c.id) return;
    _activeStream?.cancel();
    setState(() {
      _current = c;
      _sending = false;
      _activeStream = null;
    });
    _scrollToBottom();
    Navigator.of(context).maybePop();
  }

  Future<void> _newConversation() async {
    _activeStream?.cancel();
    final c = _createNew();
    setState(() {
      _conversations.insert(0, c);
      _current = c;
      _sending = false;
      _activeStream = null;
    });
    await _persist();
    if (!mounted) return;
    Navigator.of(context).maybePop();
    _scrollToBottom();
  }

  Future<void> _renameConversation(Conversation c) async {
    final controller = TextEditingController(text: c.title);
    final newTitle = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename chat'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Chat name'),
          onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (newTitle == null || newTitle.isEmpty) return;
    setState(() => c.title = newTitle);
    await _persist();
  }

  Future<void> _deleteConversation(Conversation c) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete chat?'),
        content: Text('"${c.title}" will be permanently removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final wasCurrent = _current?.id == c.id;
    if (wasCurrent) _activeStream?.cancel();
    setState(() {
      _conversations.removeWhere((x) => x.id == c.id);
      if (_conversations.isEmpty) {
        final fresh = _createNew();
        _conversations = [fresh];
        _current = fresh;
      } else if (wasCurrent) {
        _current = _conversations.first;
      }
      if (wasCurrent) {
        _sending = false;
        _activeStream = null;
      }
    });
    await _persist();
  }

  String _autoTitle(String firstUserMessage) {
    final clean = firstUserMessage.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (clean.length <= 40) return clean;
    return '${clean.substring(0, 40)}…';
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    final convo = _current;
    if (text.isEmpty || _sending || convo == null) return;

    final isFirstUserMessage =
        !convo.messages.any((m) => m.isUser);

    setState(() {
      convo.messages.add(Message(text: text, isUser: true));
      convo.updatedAt = DateTime.now();
      if (isFirstUserMessage && convo.title == 'New chat') {
        convo.title = _autoTitle(text);
      }
      _moveToTop(convo);
      _sending = true;
      _controller.clear();
    });
    _scrollToBottom();
    await _persist();

    final history = convo.messages.sublist(0, convo.messages.length - 1);
    final assistantMsg = Message(text: '', isUser: false);
    setState(() => convo.messages.add(assistantMsg));

    final handle = _agent.streamMessage(text, history: history);
    _activeStream = handle;

    final buffer = StringBuffer();
    await for (final token in handle.stream) {
      if (!mounted) return;
      if (_current?.id != convo.id) break;
      buffer.write(token);
      final idx = convo.messages.indexOf(assistantMsg);
      if (idx != -1) {
        setState(() {
          convo.messages[idx] = Message(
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
      final idx = convo.messages.indexOf(assistantMsg);
      if (idx != -1) {
        setState(() {
          convo.messages[idx] = Message(
            text: '(stopped)',
            isUser: false,
            timestamp: assistantMsg.timestamp,
          );
        });
      }
    }
    setState(() {
      _sending = false;
      _activeStream = null;
      convo.updatedAt = DateTime.now();
    });
    _scrollToBottom();
    await _persist();
  }

  void _moveToTop(Conversation c) {
    _conversations.removeWhere((x) => x.id == c.id);
    _conversations.insert(0, c);
  }

  void _stop() => _activeStream?.cancel();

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
    _activeStream?.cancel();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Widget _buildDrawer() {
    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Conversations',
                      style: TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    tooltip: 'New chat',
                    onPressed: _newConversation,
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                itemCount: _conversations.length,
                itemBuilder: (context, i) {
                  final c = _conversations[i];
                  final selected = c.id == _current?.id;
                  return ListTile(
                    selected: selected,
                    leading: const Icon(Icons.chat_bubble_outline),
                    title: Text(
                      c.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      '${c.messages.length} message${c.messages.length == 1 ? '' : 's'}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    onTap: () => _selectConversation(c),
                    trailing: PopupMenuButton<String>(
                      onSelected: (v) {
                        if (v == 'rename') _renameConversation(c);
                        if (v == 'delete') _deleteConversation(c);
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'rename', child: Text('Rename')),
                        PopupMenuItem(value: 'delete', child: Text('Delete')),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final convo = _current;
    return Scaffold(
      key: _scaffoldKey,
      drawer: _loading ? null : _buildDrawer(),
      appBar: AppBar(
        title: Text(
          convo?.title ?? 'AI Agent',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'New chat',
            onPressed: _loading ? null : _newConversation,
            icon: const Icon(Icons.edit_square),
          ),
        ],
      ),
      body: SafeArea(
        child: _loading || convo == null
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Expanded(
                    child: ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: convo.messages.length,
                      itemBuilder: (context, i) =>
                          MessageBubble(message: convo.messages[i]),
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
                              enabled: !_sending,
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
                          _sending
                              ? IconButton.filled(
                                  onPressed: _stop,
                                  tooltip: 'Stop generating',
                                  style: IconButton.styleFrom(
                                    backgroundColor:
                                        Theme.of(context).colorScheme.error,
                                    foregroundColor:
                                        Theme.of(context).colorScheme.onError,
                                  ),
                                  icon: const Icon(Icons.stop),
                                )
                              : IconButton.filled(
                                  onPressed: _send,
                                  tooltip: 'Send',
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
