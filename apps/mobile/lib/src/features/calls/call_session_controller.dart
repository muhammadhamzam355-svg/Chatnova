import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import 'call_signaling_repository.dart';
import 'webrtc_call_client.dart';

enum CallConnectionPhase {
  preparing,
  ringing,
  connecting,
  connected,
  reconnecting,
  ended,
  failed,
}

class CallSessionController {
  CallSessionController({required this.signaling, required this.client}) {
    client.onIceConnectionState = _handleIceState;
  }

  final CallSignalingRepository signaling;
  final WebRtcCallClient client;

  StreamSubscription? _callSubscription;
  StreamSubscription? _candidateSubscription;
  Timer? _ringTimeout;
  Timer? _disconnectGrace;
  String? callId;
  bool _isCaller = false;
  bool _answerApplied = false;
  bool _cleaningUp = false;

  void Function(CallConnectionPhase phase)? onPhaseChanged;
  void Function()? onRemoteCallEnded;

  Future<String> start({
    required String recipientUid,
    required bool video,
  }) async {
    _isCaller = true;
    _setPhase(CallConnectionPhase.preparing);
    client.onIceCandidate = addLocalCandidate;
    await client.initialize(video: video);

    final id = await signaling.createCall(
      recipientUid: recipientUid,
      kind: video ? CallKind.video : CallKind.audio,
    );
    callId = id;
    _listenForCall(id);
    _listenForCandidates(id);

    _setPhase(CallConnectionPhase.ringing);
    final offer = await client.createOffer();
    await signaling.setOffer(id, offer);
    _ringTimeout = Timer(const Duration(seconds: 45), () {
      if (_isCaller && !_answerApplied && callId == id) {
        unawaited(_expireUnansweredCall(id));
      }
    });
    return id;
  }

  Future<void> accept({
    required String id,
    required Map<String, dynamic> offer,
    required bool video,
  }) async {
    _isCaller = false;
    callId = id;
    _setPhase(CallConnectionPhase.preparing);
    client.onIceCandidate = addLocalCandidate;
    await client.initialize(video: video);
    await client.applyRemoteDescription(offer);
    _listenForCall(id);
    _listenForCandidates(id);

    final answer = await client.createAnswer();
    await signaling.setAnswer(id, answer);
    _setPhase(CallConnectionPhase.connecting);
  }

  void _listenForCall(String id) {
    _callSubscription?.cancel();
    _callSubscription = signaling.watchCall(id).listen(
      (snapshot) {
        if (!snapshot.exists) {
          _setPhase(CallConnectionPhase.failed);
          unawaited(_cleanup());
          return;
        }

        final data = snapshot.data();
        if (data == null) return;
        final status = data['status'] as String?;
        if (status == 'ended' ||
            status == 'declined' ||
            status == 'missed' ||
            status == 'failed') {
          _setPhase(CallConnectionPhase.ended);
          onRemoteCallEnded?.call();
          unawaited(_cleanup());
          return;
        }

        final answer = data['answer'];
        if (_isCaller && answer is Map && !_answerApplied) {
          _answerApplied = true;
          _ringTimeout?.cancel();
          _setPhase(CallConnectionPhase.connecting);
          unawaited(_applyAnswer(Map<String, dynamic>.from(answer)));
        }
      },
      onError: (_) {
        _setPhase(CallConnectionPhase.failed);
      },
    );
  }

  Future<void> _applyAnswer(Map<String, dynamic> answer) async {
    try {
      await client.applyRemoteDescription(answer);
    } catch (_) {
      _setPhase(CallConnectionPhase.failed);
      await _endWithStatus('failed');
    }
  }

  void _listenForCandidates(String id) {
    _candidateSubscription?.cancel();
    _candidateSubscription = signaling.watchRemoteCandidates(id).listen(
      (snapshot) {
        for (final change in snapshot.docChanges) {
          if (change.type != DocumentChangeType.added) continue;
          final data = change.doc.data();
          if (data != null) {
            unawaited(client.addRemoteCandidate(data).catchError((_) {}));
          }
        }
      },
      onError: (_) => _setPhase(CallConnectionPhase.failed),
    );
  }

  void _handleIceState(RTCIceConnectionState state) {
    switch (state) {
      case RTCIceConnectionState.RTCIceConnectionStateConnected:
      case RTCIceConnectionState.RTCIceConnectionStateCompleted:
        _disconnectGrace?.cancel();
        _disconnectGrace = null;
        _setPhase(CallConnectionPhase.connected);
        break;
      case RTCIceConnectionState.RTCIceConnectionStateDisconnected:
        _setPhase(CallConnectionPhase.reconnecting);
        _disconnectGrace?.cancel();
        _disconnectGrace = Timer(const Duration(seconds: 12), () {
          if (callId != null && !_cleaningUp &&
              _phaseIsReconnecting) {
            unawaited(_endWithStatus('failed'));
          }
        });
        break;
      case RTCIceConnectionState.RTCIceConnectionStateFailed:
        _setPhase(CallConnectionPhase.failed);
        unawaited(_endWithStatus('failed'));
        break;
      case RTCIceConnectionState.RTCIceConnectionStateClosed:
        _setPhase(CallConnectionPhase.ended);
        break;
      default:
        break;
    }
  }

  Future<void> addLocalCandidate(RTCIceCandidate candidate) async {
    final id = callId;
    if (id == null || _cleaningUp) return;
    final candidateValue = candidate.candidate;
    if (candidateValue == null || candidateValue.isEmpty) return;
    final data = <String, dynamic>{
      'candidate': candidateValue,
      'sdpMid': candidate.sdpMid,
      'sdpMLineIndex': candidate.sdpMLineIndex,
    };
    if (callId == id && !_cleaningUp) {
      await signaling.addIceCandidate(id, data);
    }
  }

  Future<void> _expireUnansweredCall(String id) async {
    if (callId != id || _answerApplied) return;
    await _endWithStatus('missed');
  }

  Future<void> _endWithStatus(String status) async {
    final id = callId;
    if (id == null) return;
    try {
      await signaling.endCall(id, status: status);
    } finally {
      _setPhase(status == 'failed'
          ? CallConnectionPhase.failed
          : CallConnectionPhase.ended);
      await _cleanup();
    }
  }

  Future<void> hangUp() async {
    await _endWithStatus('ended');
  }

  Future<void> _cleanup() async {
    if (_cleaningUp) return;
    _cleaningUp = true;
    _ringTimeout?.cancel();
    _ringTimeout = null;
    _disconnectGrace?.cancel();
    _disconnectGrace = null;
    await _callSubscription?.cancel();
    await _candidateSubscription?.cancel();
    _callSubscription = null;
    _candidateSubscription = null;
    await client.dispose();
    callId = null;
  }

  Future<void> dispose() async {
    if (callId != null) {
      await hangUp();
    } else {
      await _cleanup();
    }
  }

  bool get _phaseIsReconnecting => _lastPhase == CallConnectionPhase.reconnecting;
  CallConnectionPhase _lastPhase = CallConnectionPhase.preparing;

  void _setPhase(CallConnectionPhase phase) {
    _lastPhase = phase;
    onPhaseChanged?.call(phase);
  }
}
