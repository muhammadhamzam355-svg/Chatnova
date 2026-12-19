import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Firestore-backed group management.
///
/// Membership and admin checks are repeated in Firestore Security Rules; these
/// client-side checks provide clear errors but are not a security boundary.
class GroupRepository {
  GroupRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  String get _uid {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in required.');
    return user.uid;
  }

  DocumentReference<Map<String, dynamic>> _group(String id) =>
      _db.collection('conversations').doc(id);

  Future<Map<String, dynamic>> _readGroup(
    Transaction transaction,
    DocumentReference<Map<String, dynamic>> ref,
  ) async {
    final snapshot = await transaction.get(ref);
    if (!snapshot.exists) throw StateError('Group does not exist.');
    final data = snapshot.data()!;
    if (data['type'] != 'group') {
      throw StateError('This conversation is not a group.');
    }
    return data;
  }

  bool _isAdmin(Map<String, dynamic> data, String uid) =>
      List<String>.from(data['adminIds'] ?? const <String>[]).contains(uid);

  Future<String> createGroup({
    required String title,
    required List<String> memberIds,
  }) async {
    final name = title.trim();
    if (name.length < 2 || name.length > 80) {
      throw ArgumentError('Group title must be 2–80 characters.');
    }

    final uid = _uid;
    final members = <String>{...memberIds.map((id) => id.trim()), uid};
    members.removeWhere((id) => id.isEmpty);
    if (members.length < 2 || members.length > 256) {
      throw ArgumentError('A group needs 2–256 valid members.');
    }

    final ref = _db.collection('conversations').doc();
    await ref.set({
      'id': ref.id,
      'type': 'group',
      'title': name,
      'memberIds': members.toList(growable: false),
      'createdBy': uid,
      'adminIds': [uid],
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'lastMessage': null,
      'lastMessageAt': Timestamp.now(),
    });
    return ref.id;
  }

  Future<void> addMembers(String groupId, List<String> ids) async {
    final uid = _uid;
    final additions = ids.map((id) => id.trim()).where((id) => id.isNotEmpty).toSet();
    if (additions.isEmpty) return;

    final ref = _group(groupId);
    await _db.runTransaction((transaction) async {
      final data = await _readGroup(transaction, ref);
      if (!_isAdmin(data, uid)) {
        throw StateError('Only group admins can add members.');
      }
      final current = List<String>.from(data['memberIds'] ?? const <String>[]);
      final next = <String>{...current, ...additions};
      if (next.length > 256) {
        throw ArgumentError('A group cannot have more than 256 members.');
      }
      transaction.update(ref, {
        'memberIds': next.toList(growable: false),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> removeMember(String groupId, String memberUid) async {
    final actor = _uid;
    final target = memberUid.trim();
    if (target.isEmpty) throw ArgumentError('A member ID is required.');

    final ref = _group(groupId);
    await _db.runTransaction((transaction) async {
      final data = await _readGroup(transaction, ref);
      final members = List<String>.from(data['memberIds'] ?? const <String>[]);
      if (!members.contains(target)) return;

      final isSelfRemoval = actor == target;
      if (!isSelfRemoval && !_isAdmin(data, actor)) {
        throw StateError('Only group admins can remove other members.');
      }
      if (isSelfRemoval && _isAdmin(data, actor)) {
        throw StateError('Transfer admin rights before leaving the group.');
      }
      if (target == data['createdBy'] && members.length > 1) {
        throw StateError('Transfer group ownership before removing its creator.');
      }

      members.remove(target);
      final admins = List<String>.from(data['adminIds'] ?? const <String>[])
        ..remove(target);
      transaction.update(ref, {
        'memberIds': members,
        'adminIds': admins,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> promoteAdmin(String groupId, String memberUid) async {
    final actor = _uid;
    final target = memberUid.trim();
    if (target.isEmpty) throw ArgumentError('A member ID is required.');

    final ref = _group(groupId);
    await _db.runTransaction((transaction) async {
      final data = await _readGroup(transaction, ref);
      if (!_isAdmin(data, actor)) {
        throw StateError('Only group admins can promote members.');
      }
      final members = List<String>.from(data['memberIds'] ?? const <String>[]);
      if (!members.contains(target)) {
        throw StateError('Only an existing group member can become an admin.');
      }
      final admins = <String>{
        ...List<String>.from(data['adminIds'] ?? const <String>[]),
        target,
      };
      transaction.update(ref, {
        'adminIds': admins.toList(growable: false),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> leaveGroup(String groupId) => removeMember(groupId, _uid);
}
