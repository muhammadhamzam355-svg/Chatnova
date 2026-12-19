import 'package:flutter_webrtc/flutter_webrtc.dart';

class WebRtcCallClient {
  WebRtcCallClient({List<Map<String, dynamic>>? iceServers})
      : _iceServers = iceServers ?? const [
          {'urls': 'stun:stun.l.google.com:19302'},
        ];
  final List<Map<String, dynamic>> _iceServers;
  RTCPeerConnection? _peer;
  MediaStream? _localStream;
  final localRenderer = RTCVideoRenderer();
  final remoteRenderer = RTCVideoRenderer();
  bool _initialized = false;
  Future<void> Function(RTCIceCandidate candidate)? onIceCandidate;

  Future<void> initialize({required bool video}) async {
    if (_initialized) return;
    await localRenderer.initialize();
    await remoteRenderer.initialize();
    _peer = await createPeerConnection({
      'iceServers': _iceServers,
      'sdpSemantics': 'unified-plan',
      'iceCandidatePoolSize': 8,
    });
    _localStream = await navigator.mediaDevices.getUserMedia({
      'audio': true,
      'video': video ? {'facingMode': 'user', 'width': 1280, 'height': 720} : false,
    });
    localRenderer.srcObject = _localStream;
    for (final track in _localStream!.getTracks()) {
      await _peer!.addTrack(track, _localStream!);
    }
    _peer!.onIceCandidate = (candidate) {
      final callback = onIceCandidate;
      if (callback != null) callback(candidate).catchError((_) {});
    };
    _peer!.onTrack = (event) {
      if (event.streams.isNotEmpty) remoteRenderer.srcObject = event.streams.first;
    };
    _initialized = true;
  }

  Future<Map<String, dynamic>> createOffer() async {
    final peer = _peer;
    if (peer == null) throw StateError('Call client is not initialized.');
    final offer = await peer.createOffer();
    await peer.setLocalDescription(offer);
    return {'type': offer.type, 'sdp': offer.sdp};
  }

  Future<Map<String, dynamic>> createAnswer() async {
    final peer = _peer;
    if (peer == null) throw StateError('Call client is not initialized.');
    final answer = await peer.createAnswer();
    await peer.setLocalDescription(answer);
    return {'type': answer.type, 'sdp': answer.sdp};
  }

  Future<void> applyRemoteDescription(Map<String, dynamic> value) async {
    final type = value['type'] as String?;
    final sdp = value['sdp'] as String?;
    if (type == null || sdp == null) throw ArgumentError('Invalid session description.');
    await _peer?.setRemoteDescription(RTCSessionDescription(sdp, type));
  }

  Future<Map<String, dynamic>?> createIceCandidate(RTCIceCandidate candidate) async => {
    'candidate': candidate.candidate,
    'sdpMid': candidate.sdpMid,
    'sdpMLineIndex': candidate.sdpMLineIndex,
  };

  Future<void> addRemoteCandidate(Map<String, dynamic> value) async {
    await _peer?.addCandidate(RTCIceCandidate(
      value['candidate'] as String?,
      value['sdpMid'] as String?,
      value['sdpMLineIndex'] as int?,
    ));
  }

  Future<void> setMicrophoneMuted(bool muted) async {
    for (final track in _localStream?.getAudioTracks() ?? <MediaStreamTrack>[]) {
      track.enabled = !muted;
    }
  }

  Future<void> setCameraEnabled(bool enabled) async {
    for (final track in _localStream?.getVideoTracks() ?? <MediaStreamTrack>[]) {
      track.enabled = enabled;
    }
  }

  Future<void> switchCamera() async {
    final tracks = _localStream?.getVideoTracks() ?? <MediaStreamTrack>[];
    if (tracks.isNotEmpty) await Helper.switchCamera(tracks.first);
  }

  Future<void> dispose() async {
    await _peer?.close();
    await _localStream?.dispose();
    await localRenderer.dispose();
    await remoteRenderer.dispose();
    _peer = null;
    _localStream = null;
    _initialized = false;
  }
}
