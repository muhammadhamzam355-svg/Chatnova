import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../notifications/push_notification_service.dart';

class ChatActions {
  ChatActions({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  String get _uid {
    final value = _auth.currentUser?.uid;
    if (value == null) throw StateError('Sign in required.');
    return value;
  }

  DocumentReference<Map<String, dynamic>> _conversation(String id) =>
      _db.collection('conversations').doc(id);

  Future<Map<String, dynamic>> _requireMembership(
    String conversationId,
    String uid,
  ) async {
    final snapshot = await _conversation(conversationId).get();
    if (!snapshot.exists) throw StateError('Conversation does not exist.');
    final data = snapshot.data()!;
    final members = List<String>.from(data['memberIds'] ?? const <String>[]);
    if (!members.contains(uid)) {
      throw StateError('You are not a member of this conversation.');
    }
    return data;
  }

  Future<void> setTyping(String conversationId, bool typing) async {
    final uid = _uid;
    await _requireMembership(conversationId, uid);
    await _conversation(conversationId).collection('typing').doc(uid).set({
      'isTyping': typing,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchTyping(String conversationId) {
    return _conversation(conversationId)
        .collection('typing')
        .where('isTyping', isEqualTo: true)
        .snapshots()
        .map((snapshot) => snapshot);
  }

  Future<void> sendMedia({
    required String conversationId,
    required String kind,
    required String storageKey,
    String? publicUrl,
    String caption = '',
  }) async {
    const kinds = {'image', 'video', 'audio', 'document'};
    if (!kinds.contains(kind)) throw ArgumentError('Unsupported attachment type.');

    final uid = _uid;
    final cleanCaption = caption.trim();
    if (cleanCaption.length > 10000) {
      throw ArgumentError('Caption must be 10,000 characters or less.');
    }
    if (!storageKey.startsWith('users/$uid/uploads/')) {
      throw ArgumentError('The attachment does not belong to this account.');
    }

    // Media is served through short-lived authenticated download URLs. Do not
    // persist arbitrary/public URLs supplied by the client.
    final conversationData = await _requireMembership(conversationId, uid);
    final seconds = conversationData['disappearingAfterSeconds'] as int?;
    final expiresAt = seconds != null && seconds > 0
        ? Timestamp.fromDate(DateTime.now().add(Duration(seconds: seconds)))
        : null;

    final conversation = _conversation(conversationId);
    final message = conversation.collection('messages').doc();
    final batch = _db.batch();
    batch.set(message, {
      'conversationId': conversationId,
      'senderId': uid,
      'text': cleanCaption,
      'kind': kind,
      'storageKey': storageKey,
      'createdAt': FieldValue.serverTimestamp(),
      'readBy': [uid],
      'deliveredTo': <String>[],
      'edited': false,
      'deleted': false,
      if (expiresAt != null) 'expiresAt': expiresAt,
    });
    batch.update(conversation, {
      'lastMessage': cleanCaption.isEmpty ? '$kind attachment' : cleanCaption,
      'lastMessageAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'lastSenderId': uid,
    });
    await batch.commit();
    const apiBase = String.fromEnvironment('CHATNOVA_API_BASE_URL');
    if (apiBase.isNotEmpty) {
      try {
        await PushNotificationService(apiBaseUrl: apiBase).notifyMessage(
          conversationId: conversationId,
          messageId: message.id,
        );
      } catch (_) {
        // The message is already persisted; notification delivery is best effort.
      }
    }
  }

  Future<void> setPinned(String conversationId, bool pinned) async {
    final uid = _uid;
    await _requireMembership(conversationId, uid);
    await _db.collection('users').doc(uid).collection('pinnedChats').doc(conversationId)
        .set({
      'conversationId': conversationId,
      'pinned': pinned,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setArchived(String conversationId, bool archived) async {
    final uid = _uid;
    await _requireMembership(conversationId, uid);
    await _db.collection('users').doc(uid).collection('archivedChats').doc(conversationId)
        .set({
      'conversationId': conversationId,
      'archived': archived,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setDisappearingMessages(
    String conversationId,
    Duration? duration,
  ) async {
    final uid = _uid;
    await _requireMembership(conversationId, uid);
    const allowedSeconds = {null, 86400, 604800, 7776000};
    final seconds = duration?.inSeconds;
    if (!allowedSeconds.contains(seconds)) {
      throw ArgumentError('Choose 1 day, 7 days, 90 days, or off.');
    }
    await _conversation(conversationId).update({
      'disappearingAfterSeconds': seconds,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
