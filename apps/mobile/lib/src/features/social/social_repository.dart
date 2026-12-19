import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SocialRepository {
  SocialRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;
  String get _uid {
    final value = _auth.currentUser?.uid;
    if (value == null) throw StateError('Sign in required.');
    return value;
  }

  CollectionReference<Map<String, dynamic>> get _stories => _db.collection('stories');
  CollectionReference<Map<String, dynamic>> get _communities => _db.collection('communities');
  CollectionReference<Map<String, dynamic>> get _reports => _db.collection('reports');

  Future<String> publishTextStory(String text, {Duration lifetime = const Duration(hours: 24)}) async {
    final value = text.trim();
    if (value.isEmpty || value.length > 500) throw ArgumentError('Story text must contain 1–500 characters.');
    final ref = _stories.doc();
    await ref.set({
      'id': ref.id, 'ownerId': _uid, 'kind': 'text', 'text': value,
      'createdAt': FieldValue.serverTimestamp(),
      'expiresAt': Timestamp.fromDate(DateTime.now().add(lifetime)),
      'audience': 'everyone', 'viewCount': 0,
    });
    return ref.id;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchCommunities() => _communities.orderBy('createdAt', descending: true).limit(100).snapshots();

  Stream<QuerySnapshot<Map<String, dynamic>>> watchRecentStories() =>
      _stories.where('expiresAt', isGreaterThan: Timestamp.now())
        .orderBy('expiresAt').orderBy('createdAt', descending: true).limit(100).snapshots();

  Future<String> createCommunity({required String name, required String description}) async {
    final cleanName = name.trim();
    final cleanDescription = description.trim();
    if (cleanName.length < 3 || cleanName.length > 60) throw ArgumentError('Community name must be 3–60 characters.');
    if (cleanDescription.length > 500) throw ArgumentError('Description must be 500 characters or less.');
    final ref = _communities.doc();
    await ref.set({
      'id': ref.id, 'name': cleanName, 'description': cleanDescription,
      'ownerId': _uid, 'adminIds': [_uid], 'memberIds': [_uid],
      'visibility': 'public', 'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> joinCommunity(String communityId) async {
    await _communities.doc(communityId).update({
      'memberIds': FieldValue.arrayUnion([_uid]), 'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> leaveCommunity(String communityId) async {
    await _communities.doc(communityId).update({
      'memberIds': FieldValue.arrayRemove([_uid]), 'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> blockUser(String targetUid) async {
    if (targetUid == _uid) throw ArgumentError('You cannot block your own account.');
    await _db.collection('users').doc(_uid).collection('blockedUsers').doc(targetUid).set({
      'uid': targetUid, 'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> unblockUser(String targetUid) async {
    await _db.collection('users').doc(_uid).collection('blockedUsers').doc(targetUid).delete();
  }

  Future<String> reportUser({required String targetUid, required String reason, String? details}) async {
    if (targetUid == _uid) throw ArgumentError('You cannot report your own account.');
    final cleanReason = reason.trim();
    final cleanDetails = (details ?? '').trim();
    if (cleanReason.isEmpty || cleanReason.length > 80) throw ArgumentError('Choose a valid report reason.');
    final ref = _reports.doc();
    await ref.set({
      'id': ref.id, 'reporterId': _uid, 'targetUid': targetUid,
      'reason': cleanReason, 'details': cleanDetails.substring(0, cleanDetails.length.clamp(0, 1000)),
      'status': 'open', 'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }
}
