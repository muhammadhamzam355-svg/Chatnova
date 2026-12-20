import 'package:flutter_webrtc/flutter_webrtc.dart';

class WebRtcCallClient {
  WebRtcCallClient({List<Map<String, dynamic>>? iceServers})
      : _iceServers = iceServers ??
            const [
              {'urls': 'stun:stun.l.google.com:19302'},
            ];

  final List<Map<String, dynamic>> _iceServers;
  RTCPeerConnection? _peer;
  MediaStream? _localStream;
  final List<RTCIceCandidate> _pendingRemoteCandidates = [];
  final localRenderer = RTCVideoRenderer();
  final remoteRenderer = RTCVideoRenderer();

  bool _initialized = false;
  bool _remoteDescriptionSet = false;
  bool _disposed = false;

  Future<void> Function(RTCIceCandidate candidate)? onIceCandidate;
  void Function(RTCIceConnectionState state)? onIceConnectionState;
  void Function(MediaStream stream)? onRemoteStream;

  bool get isInitialized => _initialized;
  bool get hasVideoTrack =>
      (_localStream?.getVideoTracks() ?? <MediaStreamTrack>[]).isNotEmpty;
  bool get hasAudioTrack =>
      (_localStream?.getAudioTracks() ?? <MediaStreamTrack>[]).isNotEmpty;

  Future<void> initialize({required bool video}) async {
    if (_initialized) return;
    _disposed = false;
    await localRenderer.initialize();
    await remoteRenderer.initialize();

    try {
      _peer = await createPeerConnection({
        'iceServers': _iceServers,
        'sdpSemantics': 'unified-plan',
        'iceCandidatePoolSize': 8,
      });

      _peer!.onIceCandidate = (candidate) {
        if (candidate.candidate == null || candidate.candidate!.isEmpty) return;
        final callback = onIceCandidate;
        if (callback != null) {
          callback(candidate).catchError((_) {});
        }
      };
      _peer!.onIceConnectionState = (state) {
        onIceConnectionState?.call(state);
      };
      _peer!.onTrack = (event) {
        if (event.streams.isNotEmpty) {
          remoteRenderer.srcObject = event.streams.first;
          onRemoteStream?.call(event.streams.first);
        }
      };

      _localStream = await navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': video
            ? {
                'facingMode': 'user',
                'width': {'ideal': 1280},
                'height': {'ideal': 720},
                'frameRate': {'ideal': 24, 'max': 30},
              }
            : false,
      });
      localRenderer.srcObject = _localStream;
      for (final track in _localStream!.getTracks()) {
        await _peer!.addTrack(track, _localStream!);
      }
      _initialized = true;
    } catch (_) {
      await dispose();
      rethrow;
    }
  }

  Future<Map<String, dynamic>> createOffer() async {
    final peer = _requirePeer();
    final offer = await peer.createOffer({
      'offerToReceiveAudio': true,
      'offerToReceiveVideo': true,
    });
    await peer.setLocalDescription(offer);
    return {'type': offer.type, 'sdp': offer.sdp};
  }

  Future<Map<String, dynamic>> createAnswer() async {
    final peer = _requirePeer();
    final answer = await peer.createAnswer({
      'offerToReceiveAudio': true,
      'offerToReceiveVideo': true,
    });
    await peer.setLocalDescription(answer);
    return {'type': answer.type, 'sdp': answer.sdp};
  }

  Future<void> applyRemoteDescription(Map<String, dynamic> value) async {
    final type = value['type'] as String?;
    final sdp = value['sdp'] as String?;
    if (type == null || sdp == null || sdp.isEmpty) {
      throw ArgumentError('Invalid session description.');
    }
    await _requirePeer().setRemoteDescription(RTCSessionDescription(sdp, type));
    _remoteDescriptionSet = true;
    if (_pendingRemoteCandidates.isNotEmpty) {
      final queued = List<RTCIceCandidate>.of(_pendingRemoteCandidates);
      _pendingRemoteCandidates.clear();
      for (final candidate in queued) {
        await _requirePeer().addCandidate(candidate);
      }
    }
  }

  Future<void> addRemoteCandidate(Map<String, dynamic> value) async {
    final candidate = value['candidate'] as String?;
    if (candidate == null || candidate.isEmpty) return;
    final remoteCandidate = RTCIceCandidate(
      candidate,
      value['sdpMid'] as String?,
      value['sdpMLineIndex'] as int?,
    );
    if (!_remoteDescriptionSet) {
      _pendingRemoteCandidates.add(remoteCandidate);
      return;
    }
    await _requirePeer().addCandidate(remoteCandidate);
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

  Future<void> setSpeakerphoneEnabled(bool enabled) async {
    await Helper.setSpeakerphoneOn(enabled);
  }

  Future<void> switchCamera() async {
    final tracks = _localStream?.getVideoTracks() ?? <MediaStreamTrack>[];
    if (tracks.isNotEmpty) await Helper.switchCamera(tracks.first);
  }

  RTCPeerConnection _requirePeer() {
    final peer = _peer;
    if (peer == null || _disposed) {
      throw StateError('Call client is not initialized.');
    }
    return peer;
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _initialized = false;
    _remoteDescriptionSet = false;
    _pendingRemoteCandidates.clear();
    final peer = _peer;
    final stream = _localStream;
    _peer = null;
    _localStream = null;
    onIceCandidate = null;
    onIceConnectionState = null;
    onRemoteStream = null;
    await peer?.close();
    for (final track in stream?.getTracks() ?? <MediaStreamTrack>[]) {
      await track.stop();
    }
    await stream?.dispose();
    localRenderer.srcObject = null;
    remoteRenderer.srcObject = null;
    await localRenderer.dispose();
    await remoteRenderer.dispose();
  }
}
