import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class DeviceRegistration {
  DeviceRegistration({FirebaseMessaging? messaging, FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _messaging = messaging ?? FirebaseMessaging.instance,
        _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;
  final FirebaseMessaging _messaging;
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  Future<void> registerCurrentDevice() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Sign in required.');
    await _messaging.requestPermission(alert: true, badge: true, sound: true);
    final token = await _messaging.getToken();
    if (token == null || token.isEmpty) return;
    await _db.collection('users').doc(uid).collection('devices').doc(token).set({
      'token': token, 'platform': 'mobile', 'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> removeCurrentDevice() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    final token = await _messaging.getToken();
    if (token == null) return;
    await _db.collection('users').doc(uid).collection('devices').doc(token).delete();
  }
}
