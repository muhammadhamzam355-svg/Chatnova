import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class GroupRepository {
  GroupRepository({FirebaseFirestore? firestore,FirebaseAuth? auth})
      : _db=firestore??FirebaseFirestore.instance,_auth=auth??FirebaseAuth.instance;
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;
  String get _uid=>_auth.currentUser?.uid??(throw StateError('Sign in required.'));
  Future<String> createGroup({required String title,required List<String> memberIds}) async {
    final name=title.trim();
    if(name.length<2||name.length>80)throw ArgumentError('Group title must be 2–80 characters.');
    final members={...memberIds,_uid}.toList();
    if(members.length<2||members.length>256)throw ArgumentError('A group needs 2–256 members.');
    final ref=_db.collection('conversations').doc();
    await ref.set({
      'id':ref.id,'type':'group','title':name,'memberIds':members,
      'createdBy':_uid,'adminIds':[_uid],'createdAt':FieldValue.serverTimestamp(),
      'updatedAt':FieldValue.serverTimestamp(),'lastMessage':null,'lastMessageAt':Timestamp.now(),
    });
    return ref.id;
  }
  Future<void> addMembers(String groupId,List<String> ids) async {
    if(ids.isEmpty)return;
    await _db.collection('conversations').doc(groupId).update({
      'memberIds':FieldValue.arrayUnion(ids),'updatedAt':FieldValue.serverTimestamp(),
    });
  }
  Future<void> removeMember(String groupId,String uid) async {
    await _db.collection('conversations').doc(groupId).update({
      'memberIds':FieldValue.arrayRemove([uid]),'updatedAt':FieldValue.serverTimestamp(),
    });
  }
  Future<void> promoteAdmin(String groupId,String uid) async {
    await _db.collection('conversations').doc(groupId).update({
      'adminIds':FieldValue.arrayUnion([uid]),'updatedAt':FieldValue.serverTimestamp(),
    });
  }
  Future<void> leaveGroup(String groupId) async {
    await removeMember(groupId,_uid);
  }
}
