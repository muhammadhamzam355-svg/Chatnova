import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'chat_message.dart';
import '../notifications/push_notification_service.dart';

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

  Future<void> _requireMembership(String conversationId) async {
    final snapshot = await _conversations.doc(conversationId).get();
    if (!snapshot.exists) throw StateError('Conversation does not exist.');
    final members = List<String>.from(snapshot.data()?['memberIds'] ?? const <String>[]);
    if (!members.contains(_uid)) throw StateError('You are not a member of this conversation.');
  }
  String directConversationId(String a, String b) {
    if (a == b) throw ArgumentError('A direct chat needs two different users.');
    final ids = [a, b]..sort();
    return 'direct_${ids[0]}_${ids[1]}';
  }
  Future<String> openDirectConversation(String otherUid) async {
    final uid = _uid;
    if (uid == otherUid) throw ArgumentError('You cannot start a conversation with yourself.');
    final id = directConversationId(uid, otherUid);
    final ref = _conversations.doc(id);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) {
        tx.set(ref, {
          'id': id, 'type': 'direct', 'memberIds': [uid, otherUid],
          'createdBy': uid, 'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(), 'lastMessage': null,
          'lastMessageAt': Timestamp.now(),
        });
      } else {
        final members = List<String>.from(snap.data()?['memberIds'] ?? const <String>[]);
        if (!members.contains(uid) || !members.contains(otherUid)) {
          throw StateError('Conversation membership is invalid.');
        }
      }
    });
    return id;
  }
  Stream<QuerySnapshot<Map<String, dynamic>>> watchConversations() =>
      _conversations.where('memberIds', arrayContains: _uid)
          .orderBy('lastMessageAt', descending: true).snapshots();
  Stream<List<ChatMessage>> watchMessages(String id, {int limit = 80}) =>
      _conversations.doc(id).collection('messages').orderBy('createdAt')
          .limitToLast(limit).snapshots()
          .map((s) => s.docs.map(ChatMessage.fromDocument).toList(growable: false));
  Future<String> sendText({required String conversationId, required String text, String? replyToId}) async {
    final clean = text.trim();
    if (clean.isEmpty || clean.length > 10000) throw ArgumentError('Message must contain 1–10000 characters.');
    final uid = _uid;
    await _requireMembership(conversationId);
    final conversation = _conversations.doc(conversationId);
    final conversationSnapshot = await conversation.get();
    final expirySeconds = conversationSnapshot.data()?['disappearingAfterSeconds'] as int?;
    final expiresAt = expirySeconds != null && expirySeconds > 0
        ? Timestamp.fromDate(DateTime.now().add(Duration(seconds: expirySeconds))) : null;
    final message = conversation.collection('messages').doc();
    final batch = _db.batch();
    batch.set(message, {
      'conversationId': conversationId, 'senderId': uid, 'text': clean, 'kind': 'text',
      'createdAt': FieldValue.serverTimestamp(), 'deliveredTo': [], 'readBy': [uid],
      'replyToId': replyToId, 'edited': false, 'deleted': false,
      if (expiresAt != null) 'expiresAt': expiresAt,
    });
    batch.update(conversation, {
      'lastMessage': clean, 'lastMessageAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(), 'lastSenderId': uid,
    });
    await batch.commit();
    const apiBase = String.fromEnvironment('CHATNOVA_API_BASE_URL');
    if (apiBase.isNotEmpty) {
      try { await PushNotificationService(apiBaseUrl: apiBase).notifyMessage(conversationId: conversationId, messageId: message.id); } catch (_) {}
    }
    return message.id;
  }
  Future<void> markRead(String conversationId, String messageId) async {
    await _requireMembership(conversationId);
    final ref = _conversations.doc(conversationId).collection('messages').doc(messageId);
    await _db.runTransaction((tx) async {
      final snapshot = await tx.get(ref);
      if (snapshot.exists) tx.update(ref, {'readBy': FieldValue.arrayUnion([_uid])});
    });
  }
  Future<void> editText(String conversationId, String messageId, String text) async {
    final clean = text.trim();
    if (clean.isEmpty || clean.length > 10000) throw ArgumentError('Invalid message text.');
    await _requireMembership(conversationId);
    final ref = _conversations.doc(conversationId).collection('messages').doc(messageId);
    await _db.runTransaction((tx) async {
      final snapshot = await tx.get(ref);
      if (!snapshot.exists || snapshot.data()?['senderId'] != _uid || snapshot.data()?['deleted'] == true) {
        throw StateError('Only the message author can edit this message.');
      }
      tx.update(ref, {'text': clean, 'edited': true, 'editedAt': FieldValue.serverTimestamp()});
    });
  }
  Future<void> deleteForEveryone(String conversationId, String messageId) async {
    await _requireMembership(conversationId);
    final ref = _conversations.doc(conversationId).collection('messages').doc(messageId);
    await _db.runTransaction((tx) async {
      final snapshot = await tx.get(ref);
      if (!snapshot.exists || snapshot.data()?['senderId'] != _uid) {
        throw StateError('Only the message author can delete this message.');
      }
      tx.update(ref, {'text': '', 'deleted': true, 'deletedAt': FieldValue.serverTimestamp()});
    });
  }
}
