import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:livekit_client/livekit_client.dart';
import '../../core/permissions/call_permissions.dart';
import '../../core/theme/vibezzz_theme.dart';
import 'data/room_api.dart';

class RoomScreen extends StatefulWidget {
  const RoomScreen({super.key, required this.roomId});
  final String roomId;

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  final RoomApi _api = RoomApi();
  Room? _room;
  bool _connecting = true;
  bool _microphoneEnabled = true;
  bool _cameraEnabled = true;
  bool _audioPlaybackStarted = false;
  bool _microphoneBusy = false;
  bool _cameraBusy = false;
  bool _leaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _connect();
  }

  Future<void> _connect() async {
    final granted = await CallPermissions.request();

    if (!granted) {
      debugPrint('Camera or microphone permission denied');
      return;
    }

// Continue with LiveKit connection

    if (mounted) {
      setState(() {
        _connecting = true;
        _error = null;
      });
    }
    Room? pendingRoom;
    try {
      final credentials = await _api.createCallToken(
        roomId: widget.roomId,
        displayName: 'Guest',
      );

      pendingRoom = Room(
        roomOptions: const RoomOptions(
          adaptiveStream: true,
          dynacast: true,
        ),
      );
      await pendingRoom.connect(credentials.serverUrl, credentials.token);

      // Audio is the priority. If camera access fails, keep the call alive.
      await pendingRoom.localParticipant?.setMicrophoneEnabled(true);
      try {
        await pendingRoom.localParticipant?.setCameraEnabled(true);
      } catch (_) {
        _cameraEnabled = false;
      }

      if (!mounted) {
        await pendingRoom.disconnect();
        await pendingRoom.dispose();
        return;
      }

      pendingRoom.addListener(_onRoomChanged);
      setState(() {
        _room = pendingRoom;
        _connecting = false;
      });
    } catch (error) {
      try {
        await pendingRoom?.disconnect();
      } catch (_) {
        // The connection may never have been established.
      }
      await pendingRoom?.dispose();
      if (!mounted) return;
      setState(() {
        _connecting = false;
        _error = _friendlyError(error);
      });
    }
  }

  String _friendlyError(Object error) {
    final message = error.toString();
    if (message.contains('LIVEKIT_URL') || message.contains('not configured')) {
      return 'LiveKit is not configured on the backend yet. Add your LiveKit Cloud credentials to the backend .env file.';
    }
    if (message.contains('SocketException') ||
        message.contains('Connection refused')) {
      return 'Could not reach the Vibezzz API. Make sure the backend is running and the API URL is correct.';
    }
    return 'Could not join this call. Check the backend, LiveKit credentials and camera/microphone permissions.\n\n$message';
  }

  void _onRoomChanged() {
    if (!mounted) return;

    final participant = _room?.localParticipant;

    setState(() {
      if (participant != null) {
        _microphoneEnabled = participant.isMicrophoneEnabled();
        _cameraEnabled = participant.isCameraEnabled();
      }
    });
  }

  Future<void> _startAudioPlayback() async {
    final room = _room;

    if (room == null) return;

    try {
      await room.startAudio();

      if (!mounted) return;

      setState(() {
        _audioPlaybackStarted = room.canPlaybackAudio;
      });

      if (!room.canPlaybackAudio) {
        _showMessage(
          'Audio is still blocked. Check your browser sound permissions.',
        );
      }
    } catch (error) {
      if (mounted) {
        _showMessage('Could not start audio playback: $error');
      }
    }
  }

  Future<void> _toggleMicrophone() async {
    final participant = _room?.localParticipant;

    if (participant == null || _microphoneBusy) return;

    final targetState = !participant.isMicrophoneEnabled();

    setState(() {
      _microphoneBusy = true;
    });

    try {
      await participant.setMicrophoneEnabled(targetState);

      if (!mounted) return;

      // The SDK operation succeeded. Update the UI from its result.
      setState(() {
        _microphoneEnabled = targetState;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _microphoneEnabled = participant.isMicrophoneEnabled();
      });

      _showMessage('Could not change microphone: $error');
    } finally {
      if (mounted) {
        setState(() {
          _microphoneBusy = false;
        });
      }
    }
  }

  Future<void> _toggleCamera() async {
    final participant = _room?.localParticipant;

    if (participant == null || _cameraBusy) return;

    final targetState = !participant.isCameraEnabled();

    setState(() {
      _cameraBusy = true;
    });

    try {
      await participant.setCameraEnabled(targetState);

      if (!mounted) return;

      setState(() {
        _cameraEnabled = participant.isCameraEnabled();
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _cameraEnabled = participant.isCameraEnabled();
        });

        _showMessage('Camera error: $error');
      }
    } finally {
      if (mounted) {
        setState(() {
          _cameraBusy = false;
        });
      }
    }
  }

  Future<void> _leaveCall() async {
    if (_leaving) return;
    _leaving = true;
    final room = _room;
    _room = null;
    if (room != null) {
      room.removeListener(_onRoomChanged);
      await room.disconnect();
      await room.dispose();
    }
    if (mounted) context.go('/');
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    final room = _room;
    if (room != null) {
      room.removeListener(_onRoomChanged);
      room.disconnect();
      room.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final room = _room;
    final participants = <dynamic>[
      if (room?.localParticipant != null) room!.localParticipant!,
      ...?room?.remoteParticipants.values,
    ];

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: _leaveCall,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Vibe room'),
        actions: [
          if (room != null && !_audioPlaybackStarted)
            TextButton.icon(
              onPressed: _startAudioPlayback,
              icon: const Icon(Icons.volume_up_rounded),
              label: const Text('Enable audio'),
            ),
          TextButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: widget.roomId));
              _showMessage('Room code copied');
            },
            icon: const Icon(Icons.copy_rounded, size: 17),
            label: const Text('Copy code'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
              child: Column(
                children: [
                  _RoomCodeCard(roomId: widget.roomId),
                  const SizedBox(height: 10),
                  _ParticipantSummary(
                      count: participants.length, connecting: _connecting),
                  const SizedBox(height: 10),
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: VibezzzTheme.surface,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: const Color(0xFF292538)),
                      ),
                      child: _buildCallContent(participants),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _CallControls(
                    microphoneEnabled: _microphoneEnabled,
                    cameraEnabled: _cameraEnabled,
                    enabled: room != null,
                    microphoneBusy: _microphoneBusy,
                    cameraBusy: _cameraBusy,
                    onMicrophone: _toggleMicrophone,
                    onCamera: _toggleCamera,
                    onLeave: _leaveCall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCallContent(List<dynamic> participants) {
    if (_connecting) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Connecting to your room…',
                style: TextStyle(color: VibezzzTheme.muted)),
          ],
        ),
      );
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded,
                  size: 46, color: VibezzzTheme.muted),
              const SizedBox(height: 14),
              const Text('Could not start the call',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              SelectableText(_error!,
                  textAlign: TextAlign.center,
                  style:
                      const TextStyle(color: VibezzzTheme.muted, height: 1.5)),
              const SizedBox(height: 18),
              FilledButton.icon(
                  onPressed: _connect,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    if (participants.isEmpty) {
      return const Center(child: Text('Waiting for participants…'));
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns =
            constraints.maxWidth > 700 && participants.length > 1 ? 2 : 1;
        return GridView.builder(
          padding: const EdgeInsets.all(14),
          itemCount: participants.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: columns == 1 ? 16 / 10 : 4 / 3,
          ),
          itemBuilder: (context, index) => _ParticipantTile(
            key: ValueKey(participants[index].identity),
            participant: participants[index],
            isLocal: index == 0,
          ),
        );
      },
    );
  }
}

class _ParticipantSummary extends StatelessWidget {
  const _ParticipantSummary({required this.count, required this.connecting});
  final int count;
  final bool connecting;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          const Icon(Icons.groups_rounded,
              size: 18, color: VibezzzTheme.violet),
          const SizedBox(width: 8),
          Text(
            connecting
                ? 'Connecting participants…'
                : '$count ${count == 1 ? 'participant' : 'participants'} in this room',
            style: const TextStyle(
                color: VibezzzTheme.muted,
                fontSize: 12,
                fontWeight: FontWeight.w600),
          ),
          const Spacer(),
          if (!connecting)
            const Row(
              children: [
                Icon(Icons.circle, size: 7, color: Color(0xFF54D69A)),
                SizedBox(width: 6),
                Text('LIVE',
                    style: TextStyle(
                        color: Color(0xFF54D69A),
                        fontSize: 10,
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.w800)),
              ],
            ),
        ],
      );
}

class _RoomCodeCard extends StatelessWidget {
  const _RoomCodeCard({required this.roomId});
  final String roomId;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
            color: VibezzzTheme.surface,
            borderRadius: BorderRadius.circular(16)),
        child: Row(
          children: [
            const Icon(Icons.meeting_room_outlined, color: VibezzzTheme.violet),
            const SizedBox(width: 10),
            const Text('ROOM CODE',
                style: TextStyle(
                    color: VibezzzTheme.muted,
                    fontSize: 11,
                    letterSpacing: 1.2)),
            const Spacer(),
            SelectableText(roomId,
                style: const TextStyle(
                    fontWeight: FontWeight.w800, letterSpacing: 2)),
          ],
        ),
      );
}

String _qualityLabel(ConnectionQuality quality) {
  switch (quality) {
    case ConnectionQuality.excellent:
      return 'Excellent';
    case ConnectionQuality.good:
      return 'Good';
    case ConnectionQuality.poor:
      return 'Poor';
    case ConnectionQuality.lost:
      return 'Lost';
    case ConnectionQuality.unknown:
      return 'Checking';
  }
}

Color _qualityColor(ConnectionQuality quality) {
  switch (quality) {
    case ConnectionQuality.excellent:
      return const Color(0xFF54D69A);
    case ConnectionQuality.good:
      return const Color(0xFF9BD66F);
    case ConnectionQuality.poor:
      return const Color(0xFFFFB454);
    case ConnectionQuality.lost:
      return const Color(0xFFFF5268);
    case ConnectionQuality.unknown:
      return Colors.grey;
  }
}

class _ParticipantTile extends StatefulWidget {
  const _ParticipantTile(
      {super.key, required this.participant, required this.isLocal});
  final dynamic participant;
  final bool isLocal;

  @override
  State<_ParticipantTile> createState() => _ParticipantTileState();
}

class _ParticipantTileState extends State<_ParticipantTile> {
  @override
  void initState() {
    super.initState();
    widget.participant.addListener(_onParticipantChanged);
  }

  @override
  void didUpdateWidget(covariant _ParticipantTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.participant, widget.participant)) {
      oldWidget.participant.removeListener(_onParticipantChanged);
      widget.participant.addListener(_onParticipantChanged);
    }
  }

  @override
  void dispose() {
    widget.participant.removeListener(_onParticipantChanged);
    super.dispose();
  }

  void _onParticipantChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final publications = widget.participant.videoTrackPublications as List;
    VideoTrack? videoTrack;
    for (final publication in publications) {
      final track = publication.track;
      if (track is VideoTrack && !publication.isScreenShare) {
        videoTrack = track;
        break;
      }
    }

    final microphoneOn = !(widget.participant.isMuted as bool);
    final cameraOn = widget.participant.isCameraEnabled() as bool;
    final speaking = widget.participant.isSpeaking as bool;
    final connectionQuality =
        widget.participant.connectionQuality as ConnectionQuality;

    final qualityLabel = _qualityLabel(connectionQuality);
    final qualityColor = _qualityColor(connectionQuality);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: speaking ? VibezzzTheme.violet : const Color(0xFF292538),
          width: speaking ? 2.2 : 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (videoTrack != null)
              VideoTrackRenderer(videoTrack, fit: VideoViewFit.cover)
            else
              Container(
                color: VibezzzTheme.surfaceAlt,
                child: const Center(
                    child: Icon(Icons.person_rounded,
                        size: 64, color: VibezzzTheme.muted)),
              ),
            Positioned(
              right: 12,
              top: 12,
              child: Row(
                children: [
                  _ParticipantStatusIcon(
                    icon: microphoneOn
                        ? Icons.mic_rounded
                        : Icons.mic_off_rounded,
                    active: microphoneOn,
                    tooltip:
                        microphoneOn ? 'Microphone on' : 'Microphone muted',
                  ),
                  const SizedBox(width: 6),
                  _ParticipantStatusIcon(
                    icon: cameraOn
                        ? Icons.videocam_rounded
                        : Icons.videocam_off_rounded,
                    active: cameraOn,
                    tooltip: cameraOn ? 'Camera on' : 'Camera off',
                  ),
                  Positioned(
                    left: 12,
                    top: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.68),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.network_check_rounded,
                            size: 14,
                            color: qualityColor,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            qualityLabel,
                            style: TextStyle(
                              color: qualityColor,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 12,
              bottom: 12,
              child: DecoratedBox(
                decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.58),
                    borderRadius: BorderRadius.circular(10)),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Text(
                    '${widget.participant.name}${widget.isLocal ? ' (You)' : ''}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ParticipantStatusIcon extends StatelessWidget {
  const _ParticipantStatusIcon(
      {required this.icon, required this.active, required this.tooltip});
  final IconData icon;
  final bool active;
  final String tooltip;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.62),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Padding(
            padding: const EdgeInsets.all(7),
            child: Icon(icon,
                size: 16,
                color: active ? Colors.white : const Color(0xFFFF7185)),
          ),
        ),
      );
}

class _CallControls extends StatelessWidget {
  const _CallControls({
    required this.microphoneEnabled,
    required this.cameraEnabled,
    required this.enabled,
    required this.onMicrophone,
    required this.onCamera,
    required this.onLeave,
    required this.microphoneBusy,
    required this.cameraBusy,
  });

  final bool microphoneEnabled;
  final bool cameraEnabled;
  final bool enabled;
  final VoidCallback onMicrophone;
  final VoidCallback onCamera;
  final VoidCallback onLeave;
  final bool microphoneBusy;
  final bool cameraBusy;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
            color: VibezzzTheme.surface,
            borderRadius: BorderRadius.circular(20)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _ControlButton(
              icon:
                  microphoneEnabled ? Icons.mic_rounded : Icons.mic_off_rounded,
              label: microphoneBusy
                  ? 'Please wait...'
                  : microphoneEnabled
                      ? 'Mute'
                      : 'Unmute',
              onPressed: enabled && !microphoneBusy ? onMicrophone : null,
            ),
            const SizedBox(width: 12),
            _ControlButton(
              icon: cameraEnabled
                  ? Icons.videocam_rounded
                  : Icons.videocam_off_rounded,
              label: cameraBusy
                  ? 'Please wait...'
                  : cameraEnabled
                      ? 'Camera off'
                      : 'Camera on',
              onPressed: enabled && !cameraBusy ? onCamera : null,
            ),
            const SizedBox(width: 18),
            FilledButton.icon(
              onPressed: onLeave,
              style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFB93852),
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 14)),
              icon: const Icon(Icons.call_end_rounded),
              label: const Text('Leave call'),
            ),
          ],
        ),
      );
}

class _ControlButton extends StatelessWidget {
  const _ControlButton(
      {required this.icon, required this.label, required this.onPressed});
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        label: Text(label),
        style: OutlinedButton.styleFrom(
            foregroundColor: Colors.white,
            side: const BorderSide(color: Color(0xFF393449)),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13)),
      );
}
