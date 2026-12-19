import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'call_signaling_repository.dart';
import 'webrtc_call_client.dart';

class CallSessionController {
  CallSessionController({required this.signaling,required this.client});
  final CallSignalingRepository signaling;
  final WebRtcCallClient client;
  StreamSubscription? _callSubscription;
  StreamSubscription? _candidateSubscription;
  String? callId;
  bool _applyingRemote = false;

  Future<String> start({required String recipientUid,required bool video}) async {
    client.onIceCandidate = addLocalCandidate;
    await client.initialize(video:video);
    final id=await signaling.createCall(recipientUid:recipientUid,kind:video?CallKind.video:CallKind.audio);
    callId=id;
    final offer=await client.createOffer();
    await signaling.setOffer(id,offer);
    _listenForCandidates(id);
    _callSubscription=signaling.watchCall(id).listen((snapshot) async {
      final answer=snapshot.data()?['answer'];
      if(answer is Map && !_applyingRemote) {
        _applyingRemote=true;
        try { await client.applyRemoteDescription(Map<String,dynamic>.from(answer)); } finally { _applyingRemote=false; }
      }
    });
    return id;
  }

  Future<void> accept({required String id,required Map<String,dynamic> offer,required bool video}) async {
    client.onIceCandidate = addLocalCandidate;
    await client.initialize(video:video);
    callId=id;
    await client.applyRemoteDescription(offer);
    final answer=await client.createAnswer();
    await signaling.setAnswer(id,answer);
    _listenForCandidates(id);
  }

  void _listenForCandidates(String id) {
    _candidateSubscription?.cancel();
    _candidateSubscription=signaling.watchRemoteCandidates(id).listen((snapshot) {
      for(final change in snapshot.docChanges) {
        if(change.type==DocumentChangeType.added) {
          final data=change.doc.data();
          if(data!=null)client.addRemoteCandidate(data).catchError((_) {});
        }
      }
    });
  }

  Future<void> addLocalCandidate(RTCIceCandidate candidate) async {
    final id=callId;
    if(id==null)return;
    final data=await client.createIceCandidate(candidate);
    if(data!=null)await signaling.addIceCandidate(id,data);
  }

  Future<void> hangUp() async {
    final id=callId;
    if(id!=null)await signaling.endCall(id);
    await _callSubscription?.cancel();
    await _candidateSubscription?.cancel();
    await client.dispose();
    callId=null;
  }

  Future<void> dispose() async {
    await _callSubscription?.cancel();
    await _candidateSubscription?.cancel();
    await client.dispose();
  }
}
