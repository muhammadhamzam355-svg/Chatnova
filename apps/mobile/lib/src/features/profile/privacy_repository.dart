import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PrivacyRepository {
  PrivacyRepository({FirebaseFirestore? firestore,FirebaseAuth? auth})
      : _db=firestore??FirebaseFirestore.instance,_auth=auth??FirebaseAuth.instance;
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;
  String get _uid=>_auth.currentUser?.uid??(throw StateError('Sign in required.'));
  DocumentReference<Map<String,dynamic>> get _settings=>_db.collection('users').doc(_uid).collection('settings').doc('privacy');
  Stream<DocumentSnapshot<Map<String,dynamic>>> watch()=>_settings.snapshots();
  Future<void> update({
    String lastSeen='everyone',String photo='everyone',String about='everyone',
    bool readReceipts=true,bool onlineStatus=true,
  }) async {
    const audience={'everyone','contacts','nobody'};
    if(!audience.contains(lastSeen)||!audience.contains(photo)||!audience.contains(about))throw ArgumentError('Invalid privacy audience.');
    await _settings.set({
      'lastSeen':lastSeen,'photo':photo,'about':about,
      'readReceipts':readReceipts,'onlineStatus':onlineStatus,
      'updatedAt':FieldValue.serverTimestamp(),
    },SetOptions(merge:true));
  }
}
