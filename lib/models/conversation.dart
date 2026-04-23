import 'message.dart';

class Conversation {
  final String id;
  String title;
  List<Message> messages;
  DateTime updatedAt;

  Conversation({
    required this.id,
    required this.title,
    required this.messages,
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'updatedAt': updatedAt.toIso8601String(),
        'messages': messages.map((m) => m.toJson()).toList(),
      };

  factory Conversation.fromJson(Map<String, dynamic> json) => Conversation(
        id: json['id'] as String,
        title: json['title'] as String? ?? 'New chat',
        updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
            DateTime.now(),
        messages: ((json['messages'] as List?) ?? [])
            .map((e) => Message.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
