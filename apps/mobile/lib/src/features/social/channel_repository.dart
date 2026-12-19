import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChannelRepository {
 ChannelRepository({FirebaseFirestore? firestore,FirebaseAuth? auth})
  :_db=firestore??FirebaseFirestore.instance,_auth=auth??FirebaseAuth.instance;
 final FirebaseFirestore _db;final FirebaseAuth _auth;
 String get _uid=>_auth.currentUser?.uid??(throw StateError('Sign in required.'));
 CollectionReference<Map<String,dynamic>> get _channels=>_db.collection('channels');
 Stream<QuerySnapshot<Map<String,dynamic>>> watchChannels()=>_channels.orderBy('createdAt',descending:true).limit(100).snapshots();
 Future<String> createChannel({required String name,required String description})async{
  final clean=name.trim(),about=description.trim();
  if(clean.length<3||clean.length>60||about.length>500)throw ArgumentError('Channel details are invalid.');
  final ref=_channels.doc();
  await ref.set({'id':ref.id,'name':clean,'description':about,'ownerId':_uid,'adminIds':[_uid],'followerIds':[_uid],'createdAt':FieldValue.serverTimestamp(),'updatedAt':FieldValue.serverTimestamp()});
  return ref.id;
 }
 Future<void> follow(String channelId)async=>_channels.doc(channelId).update({'followerIds':FieldValue.arrayUnion([_uid]),'updatedAt':FieldValue.serverTimestamp()});
 Future<void> unfollow(String channelId)async=>_channels.doc(channelId).update({'followerIds':FieldValue.arrayRemove([_uid]),'updatedAt':FieldValue.serverTimestamp()});
 Future<void> publishPost({required String channelId,required String text})async{
  final clean=text.trim();if(clean.isEmpty||clean.length>5000)throw ArgumentError('Post must contain 1–5000 characters.');
  await _channels.doc(channelId).collection('posts').add({'authorId':_uid,'text':clean,'createdAt':FieldValue.serverTimestamp()});
 }
 Stream<QuerySnapshot<Map<String,dynamic>>> watchPosts(String channelId)=>_channels.doc(channelId).collection('posts').orderBy('createdAt',descending:true).limit(50).snapshots();
}
