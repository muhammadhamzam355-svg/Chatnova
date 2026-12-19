import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChatActions {
  ChatActions({FirebaseFirestore? firestore,FirebaseAuth? auth})
      : _db=firestore??FirebaseFirestore.instance,_auth=auth??FirebaseAuth.instance;
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;
  String get _uid=>_auth.currentUser?.uid??(throw StateError('Sign in required.'));
  DocumentReference<Map<String,dynamic>> _conversation(String id)=>_db.collection('conversations').doc(id);

  Future<void> setTyping(String conversationId,bool typing) async {
    await _conversation(conversationId).collection('typing').doc(_uid).set({
      'isTyping':typing,'updatedAt':FieldValue.serverTimestamp(),
    });
  }
  Stream<QuerySnapshot<Map<String,dynamic>>> watchTyping(String conversationId)=>
      _conversation(conversationId).collection('typing').where('isTyping',isEqualTo:true).snapshots();
  Future<void> sendMedia({
    required String conversationId,required String kind,required String storageKey,
    String? publicUrl,String caption='',
  }) async {
    const kinds={'image','video','audio','document'};
    if(!kinds.contains(kind))throw ArgumentError('Unsupported attachment type.');
    final uid=_uid,conversation=_conversation(conversationId);
    final conversationSnapshot=await conversation.get();
    final seconds=conversationSnapshot.data()?['disappearingAfterSeconds'] as int?;
    final expiresAt=seconds!=null&&seconds>0?Timestamp.fromDate(DateTime.now().add(Duration(seconds:seconds))):null;
    final message=conversation.collection('messages').doc();
    final batch=_db.batch();
    batch.set(message,{
      'conversationId':conversationId,'senderId':uid,'text':caption.trim(),
      'kind':kind,'storageKey':storageKey,'mediaUrl':publicUrl,
      'createdAt':FieldValue.serverTimestamp(),'readBy':[uid],'deliveredTo':[],
      'edited':false,'deleted':false,
      if(expiresAt!=null)'expiresAt':expiresAt,
    });
    batch.update(conversation,{
      'lastMessage':caption.trim().isEmpty?'$kind attachment':caption.trim(),
      'lastMessageAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp(),'lastSenderId':uid,
    });
    await batch.commit();
  }
  Future<void> setPinned(String conversationId,bool pinned) async {
    await _db.collection('users').doc(_uid).collection('pinnedChats').doc(conversationId)
      .set({'conversationId':conversationId,'pinned':pinned,'updatedAt':FieldValue.serverTimestamp()});
  }
  Future<void> setArchived(String conversationId,bool archived) async {
    await _db.collection('users').doc(_uid).collection('archivedChats').doc(conversationId)
      .set({'conversationId':conversationId,'archived':archived,'updatedAt':FieldValue.serverTimestamp()});
  }
  Future<void> setDisappearingMessages(String conversationId,Duration? duration) async {
    await _conversation(conversationId).update({
      'disappearingAfterSeconds':duration?.inSeconds,
      'updatedAt':FieldValue.serverTimestamp(),
    });
  }
}
