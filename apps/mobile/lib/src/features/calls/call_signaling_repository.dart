import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../notifications/push_notification_service.dart';

enum CallKind { audio, video }

class CallSignalingRepository {
  CallSignalingRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;
  String get _uid {
    final value = _auth.currentUser?.uid;
    if (value == null) throw StateError('Sign in required.');
    return value;
  }
  CollectionReference<Map<String, dynamic>> get _calls => _db.collection('calls');

  Future<String> createCall({required String recipientUid, required CallKind kind}) async {
    if (recipientUid == _uid) throw ArgumentError('You cannot call yourself.');
    final ref = _calls.doc();
    await ref.set({
      'id': ref.id, 'callerId': _uid, 'recipientId': recipientUid,
      'kind': kind.name, 'status': 'ringing', 'createdAt': FieldValue.serverTimestamp(),
      'participants': [_uid, recipientUid], 'offer': null, 'answer': null,
    });
    const apiBase = String.fromEnvironment('CHATNOVA_API_BASE_URL');
    if (apiBase.isNotEmpty) {
      try { await PushNotificationService(apiBaseUrl: apiBase).notifyCall(callId: ref.id); } catch (_) {}
    }
    return ref.id;
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchCall(String callId) => _calls.doc(callId).snapshots();

  Stream<QuerySnapshot<Map<String, dynamic>>> watchIncoming() => _calls
      .where('recipientId', isEqualTo: _uid)
      .where('status', isEqualTo: 'ringing')
      .orderBy('createdAt', descending: true).snapshots();

  Stream<QuerySnapshot<Map<String, dynamic>>> watchRecentCalls() => _calls
      .where('participants', arrayContains: _uid)
      .orderBy('createdAt', descending: true).limit(50).snapshots();

  Future<void> setOffer(String callId, Map<String, dynamic> offer) async {
    await _calls.doc(callId).update({'offer': offer, 'updatedAt': FieldValue.serverTimestamp()});
  }

  Future<void> setAnswer(String callId, Map<String, dynamic> answer) async {
    await _calls.doc(callId).update({'answer': answer, 'status': 'connected', 'updatedAt': FieldValue.serverTimestamp()});
  }

  Future<void> addIceCandidate(String callId, Map<String, dynamic> candidate) async {
    await _calls.doc(callId).collection('candidates').add({
      ...candidate, 'senderId': _uid, 'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchRemoteCandidates(String callId) =>
      _calls.doc(callId).collection('candidates')
        .where('senderId', isNotEqualTo: _uid).orderBy('senderId').orderBy('createdAt').snapshots();

  Future<void> endCall(String callId, {String status = 'ended'}) async {
    const allowed = {'ended', 'declined', 'missed', 'failed'};
    if (!allowed.contains(status)) throw ArgumentError('Unsupported call status.');
    await _calls.doc(callId).update({
      'status': status, 'endedAt': FieldValue.serverTimestamp(), 'endedBy': _uid,
    });
  }
}
