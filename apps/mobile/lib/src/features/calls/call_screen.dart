import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import '../../theme/app_theme.dart';
import 'call_session_controller.dart';
import 'call_signaling_repository.dart';
import 'webrtc_call_client.dart';

class CallScreen extends StatefulWidget {
  final String? recipientUid;
  final String? callId;
  final String recipientName;
  final Map<String, dynamic>? offer;
  final bool video;

  const CallScreen({
    super.key,
    this.recipientUid,
    this.callId,
    this.offer,
    required this.recipientName,
    this.video = false,
  });

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> with WidgetsBindingObserver {
  late final WebRtcCallClient _client;
  late final CallSessionController _session;

  bool _muted = false;
  bool _camera = true;
  bool _speaker = true;
  bool _ready = false;
  bool _remoteEnded = false;
  bool _cameraPausedForLifecycle = false;
  CallConnectionPhase _phase = CallConnectionPhase.preparing;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _client = WebRtcCallClient();
    _session = CallSessionController(
      signaling: CallSignalingRepository(),
      client: _client,
    );
    _session.onPhaseChanged = (phase) {
      if (mounted) setState(() => _phase = phase);
    };
    _session.onRemoteCallEnded = () {
      if (mounted) setState(() => _remoteEnded = true);
    };
    _client.onRemoteStream = (_) {
      if (mounted) setState(() {});
    };
    _begin();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_client.isInitialized || !widget.video) return;
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      if (_camera) {
        _cameraPausedForLifecycle = true;
        unawaited(_client.setCameraEnabled(false));
      }
    } else if (state == AppLifecycleState.resumed &&
        _cameraPausedForLifecycle) {
      _cameraPausedForLifecycle = false;
      if (_camera) unawaited(_client.setCameraEnabled(true));
    }
  }

  Future<void> _begin() async {
    try {
      if (widget.callId != null && widget.offer != null) {
        await _session.accept(
          id: widget.callId!,
          offer: widget.offer!,
          video: widget.video,
        );
      } else if (widget.recipientUid != null) {
        await _session.start(
          recipientUid: widget.recipientUid!,
          video: widget.video,
        );
      } else {
        throw StateError('Call target missing');
      }
      await _client.setSpeakerphoneEnabled(_speaker);
      if (mounted) setState(() => _ready = true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Call start nahi ho saki. Mic/camera permission aur network check karein.';
          _phase = CallConnectionPhase.failed;
        });
      }
    }
  }

  Future<void> _finish() async {
    try {
      await _session.hangUp();
    } finally {
      if (mounted) Navigator.of(context).maybePop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _session.dispose();
    super.dispose();
  }

  String get _statusText {
    if (_error != null) return _error!;
    if (_remoteEnded || _phase == CallConnectionPhase.ended) return 'Call ended';
    switch (_phase) {
      case CallConnectionPhase.preparing:
        return 'Preparing call…';
      case CallConnectionPhase.ringing:
        return 'Ringing…';
      case CallConnectionPhase.connecting:
        return 'Connecting…';
      case CallConnectionPhase.connected:
        return 'Connected';
      case CallConnectionPhase.reconnecting:
        return 'Network unstable — reconnecting…';
      case CallConnectionPhase.failed:
        return 'Connection failed. Network ya permissions check karein.';
      case CallConnectionPhase.ended:
        return 'Call ended';
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasRemoteVideo = widget.video && _client.remoteRenderer.srcObject != null;
    final hasLocalVideo = widget.video && _client.isInitialized && _client.hasVideoTrack;

    return Scaffold(
      backgroundColor: const Color(0xFF11121C),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text(widget.video ? 'Video call' : 'Voice call'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (hasRemoteVideo)
                    RTCVideoView(
                      _client.remoteRenderer,
                      objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                    )
                  else
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 118,
                            height: 118,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                colors: [Color(0xFF2588F4), Color(0xFF6545E8)],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.brand.withValues(alpha: .3),
                                  blurRadius: 35,
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                widget.recipientName.isEmpty
                                    ? 'C'
                                    : widget.recipientName.substring(0, 1).toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 42,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Text(
                            widget.recipientName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 23,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Text(
                              _statusText,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white70),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (hasLocalVideo)
                    Positioned(
                      right: 16,
                      top: 16,
                      width: 112,
                      height: 156,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: RTCVideoView(
                          _client.localRenderer,
                          mirror: true,
                          objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 18, 12, 30),
              child: _remoteEnded
                  ? _control(
                      Icons.check,
                      'Done',
                      () => Navigator.of(context).maybePop(),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _control(
                          _muted ? Icons.mic_off : Icons.mic,
                          _muted ? 'Unmute' : 'Mute',
                          () async {
                            final next = !_muted;
                            await _client.setMicrophoneMuted(next);
                            if (mounted) setState(() => _muted = next);
                          },
                        ),
                        _control(
                          _speaker ? Icons.volume_up : Icons.hearing,
                          _speaker ? 'Speaker' : 'Earpiece',
                          () async {
                            final next = !_speaker;
                            await _client.setSpeakerphoneEnabled(next);
                            if (mounted) setState(() => _speaker = next);
                          },
                        ),
                        if (widget.video)
                          _control(
                            _camera ? Icons.videocam : Icons.videocam_off,
                            _camera ? 'Camera off' : 'Camera on',
                            () async {
                              final next = !_camera;
                              await _client.setCameraEnabled(next);
                              if (mounted) setState(() => _camera = next);
                            },
                          ),
                        if (widget.video)
                          _control(
                            Icons.cameraswitch,
                            'Flip',
                            _client.switchCamera,
                          ),
                        _control(
                          Icons.call_end,
                          'End',
                          _finish,
                          danger: true,
                        ),
                      ],
                    ),
            ),
            if (!_ready && _error == null)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: LinearProgressIndicator(minHeight: 2),
              ),
          ],
        ),
      ),
    );
  }

  Widget _control(
    IconData icon,
    String label,
    VoidCallback onTap, {
    bool danger = false,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          onPressed: onTap,
          style: IconButton.styleFrom(
            backgroundColor: danger ? Colors.red : Colors.white.withValues(alpha: .14),
            foregroundColor: Colors.white,
            fixedSize: const Size(54, 54),
          ),
          icon: Icon(icon),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
      ],
    );
  }
}
