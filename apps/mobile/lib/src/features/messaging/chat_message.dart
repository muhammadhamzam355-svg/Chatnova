import 'package:cloud_firestore/cloud_firestore.dart';

enum MessageKind { text, image, video, audio, document, location, contact, system }

class ChatMessage {
  final String id, conversationId, senderId, text;
  final MessageKind kind;
  final DateTime createdAt;
  final List<String> deliveredTo, readBy;
  final String? replyToId, mediaUrl;
  final bool edited, deleted;

  const ChatMessage({
    required this.id, required this.conversationId, required this.senderId,
    required this.text, required this.kind, required this.createdAt,
    this.deliveredTo = const [], this.readBy = const [],
    this.replyToId, this.mediaUrl, this.edited = false, this.deleted = false,
  });

  factory ChatMessage.fromDocument(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final rawKind = data['kind'] as String? ?? 'text';
    return ChatMessage(
      id: doc.id,
      conversationId: data['conversationId'] as String? ?? '',
      senderId: data['senderId'] as String? ?? '',
      text: data['text'] as String? ?? '',
      kind: MessageKind.values.firstWhere((e) => e.name == rawKind, orElse: () => MessageKind.text),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.fromMillisecondsSinceEpoch(0),
      deliveredTo: List<String>.from(data['deliveredTo'] ?? const []),
      readBy: List<String>.from(data['readBy'] ?? const []),
      replyToId: data['replyToId'] as String?,
      mediaUrl: data['mediaUrl'] as String?,
      edited: data['edited'] as bool? ?? false,
      deleted: data['deleted'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
    'conversationId': conversationId, 'senderId': senderId, 'text': text,
    'kind': kind.name, 'createdAt': Timestamp.fromDate(createdAt),
    'deliveredTo': deliveredTo, 'readBy': readBy,
    if (replyToId != null) 'replyToId': replyToId,
    if (mediaUrl != null) 'mediaUrl': mediaUrl,
    'edited': edited, 'deleted': deleted,
  };
}
