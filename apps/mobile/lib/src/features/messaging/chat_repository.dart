import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'chat_message.dart';

class ChatRepository {
  ChatRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;
  String get _uid {
    final user = _auth.currentUser;
    if (user == null) throw StateError('A signed-in user is required.');
    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> get _conversations => _db.collection('conversations');

  String directConversationId(String firstUid, String secondUid) {
    if (firstUid == secondUid) throw ArgumentError('A direct chat needs two different users.');
    final ids = [firstUid, secondUid]..sort();
    return 'direct_${ids[0]}_${ids[1]}';
  }

  Future<String> openDirectConversation(String otherUid) async {
    final uid = _uid;
    if (uid == otherUid) throw ArgumentError('You cannot start a conversation with yourself.');
    final id = directConversationId(uid, otherUid);
    final ref = _conversations.doc(id);
    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);
      if (!snapshot.exists) {
        transaction.set(ref, {
          'id': id, 'type': 'direct', 'memberIds': [uid, otherUid],
          'createdBy': uid, 'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(), 'lastMessage': null, 'lastMessageAt': null,
        });
      } else if (!(snapshot.data()?['memberIds'] as List<dynamic>? ?? []).contains(uid)) {
        throw StateError('Conversation membership is invalid.');
      }
    });
    return id;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchConversations() =>
      _conversations.where('memberIds', arrayContains: _uid)
        .orderBy('lastMessageAt', descending: true).snapshots();

  Stream<List<ChatMessage>> watchMessages(String conversationId, {int limit = 50}) =>
      _conversations.doc(conversationId).collection('messages')
        .orderBy('createdAt').limitToLast(limit).snapshots()
        .map((snapshot) => snapshot.docs.map(ChatMessage.fromDocument).toList(growable: false));

  Future<String> sendText({required String conversationId, required String text, String? replyToId}) async {
    final cleanText = text.trim();
    if (cleanText.isEmpty || cleanText.length > 10000) throw ArgumentError('Message must contain 1–10000 characters.');
    final uid = _uid;
    final conversation = _conversations.doc(conversationId);
    final message = conversation.collection('messages').doc();
    final data = ChatMessage(
      id: message.id, conversationId: conversationId, senderId: uid,
      text: cleanText, kind: MessageKind.text, createdAt: DateTime.now(), replyToId: replyToId,
    ).toMap()..['createdAt'] = FieldValue.serverTimestamp();
    final batch = _db.batch();
    batch.set(message, data);
    batch.update(conversation, {
      'lastMessage': cleanText, 'lastMessageAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(), 'lastSenderId': uid,
    });
    await batch.commit();
    return message.id;
  }

  Future<void> markRead(String conversationId, String messageId) async {
    await _conversations.doc(conversationId).collection('messages').doc(messageId).update({
      'readBy': FieldValue.arrayUnion([_uid]),
    });
  }

  Future<void> editText(String conversationId, String messageId, String text) async {
    final cleanText = text.trim();
    if (cleanText.isEmpty || cleanText.length > 10000) throw ArgumentError('Invalid message text.');
    await _conversations.doc(conversationId).collection('messages').doc(messageId).update({
      'text': cleanText, 'edited': true, 'editedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteForEveryone(String conversationId, String messageId) async {
    await _conversations.doc(conversationId).collection('messages').doc(messageId).update({
      'text': '', 'deleted': true, 'deletedAt': FieldValue.serverTimestamp(),
    });
  }
}
