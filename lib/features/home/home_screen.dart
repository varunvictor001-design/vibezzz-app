import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/vibezzz_theme.dart';
import '../rooms/data/room_api.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _joinController = TextEditingController();
  final _nameController = TextEditingController(text: 'My Vibe Room');
  bool _privateRoom = true;
  bool _busy = false;
  final _roomApi = RoomApi();

  @override
  void dispose() {
    _joinController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _createRoom() async {
    final name = _nameController.text.trim();

    if (name.length < 2 || _busy) return;

    setState(() => _busy = true);

    try {
      debugPrint('VIBEZZZ: Creating room...');

      final room = await _roomApi.createRoom(
        name: name,
        isPrivate: _privateRoom,
      );

      debugPrint('VIBEZZZ: Room created: ${room.id}');

      if (mounted) {
        context.go('/room/${room.id}');
      }
    } catch (error, stackTrace) {
      debugPrint('VIBEZZZ CREATE ROOM ERROR: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (mounted) {
        _showError('Room creation failed: $error');
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _joinRoom() async {
    final id = _joinController.text.trim();
    if (id.isEmpty || _busy) return;
    setState(() => _busy = true);
    try {
      final room = await _roomApi.getRoom(id);
      if (mounted) context.go('/room/${room.id}');
    } catch (error) {
      if (mounted) _showError('Room not found, or the API is unreachable.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 760;
    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            if (wide) const _SideRail(),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1040),
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                        horizontal: wide ? 44 : 22, vertical: 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(colors: [
                                  VibezzzTheme.violet,
                                  Color(0xFF5C43B8)
                                ]),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(Icons.graphic_eq_rounded,
                                  color: Colors.white),
                            ),
                            const SizedBox(width: 12),
                            const Text('vibezzz',
                                style: TextStyle(
                                    fontSize: 25,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -1)),
                            const Spacer(),
                            const CircleAvatar(
                                backgroundColor: VibezzzTheme.surfaceAlt,
                                child: Icon(Icons.person_outline)),
                          ],
                        ),
                        const SizedBox(height: 58),
                        const Text('Your people.\nYour space. Your vibe.',
                            style: TextStyle(
                                fontSize: 42,
                                height: 1.08,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -1.5)),
                        const SizedBox(height: 16),
                        const Text(
                            'Call, watch and listen together, without making your network suffer for it.',
                            style: TextStyle(
                                color: VibezzzTheme.muted,
                                fontSize: 16,
                                height: 1.5)),
                        const SizedBox(height: 36),
                        LayoutBuilder(builder: (context, constraints) {
                          final stacked = constraints.maxWidth < 650;
                          final create = _CreateRoomCard(
                            nameController: _nameController,
                            isPrivate: _privateRoom,
                            onPrivateChanged: (value) =>
                                setState(() => _privateRoom = value),
                            onCreate: _createRoom,
                            busy: _busy,
                          );
                          final join = _JoinRoomCard(
                              controller: _joinController,
                              onJoin: _joinRoom,
                              busy: _busy);
                          if (stacked)
                            return Column(children: [
                              create,
                              const SizedBox(height: 16),
                              join
                            ]);
                          return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: create),
                                const SizedBox(width: 16),
                                Expanded(child: join)
                              ]);
                        }),
                        const SizedBox(height: 36),
                        const Text('BUILT FOR BEING TOGETHER',
                            style: TextStyle(
                                color: VibezzzTheme.muted,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.5)),
                        const SizedBox(height: 16),
                        const Wrap(spacing: 12, runSpacing: 12, children: [
                          _FeatureChip(
                              icon: Icons.videocam_outlined,
                              label: 'Adaptive video'),
                          _FeatureChip(
                              icon: Icons.movie_outlined,
                              label: 'Watch together'),
                          _FeatureChip(
                              icon: Icons.music_note_rounded,
                              label: 'Shared music'),
                          _FeatureChip(
                              icon: Icons.chat_bubble_outline,
                              label: 'Room chat'),
                        ]),
                        const SizedBox(height: 28),
                        const Text(
                            'Early build · Calls and synced media are being wired up next.',
                            style: TextStyle(
                                color: VibezzzTheme.muted, fontSize: 12)),
                      ],
                    ),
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

class _SideRail extends StatelessWidget {
  const _SideRail();
  @override
  Widget build(BuildContext context) => Container(
        width: 78,
        decoration: const BoxDecoration(
            border: Border(right: BorderSide(color: Color(0xFF242131)))),
        child: const Column(children: [
          SizedBox(height: 30),
          Icon(Icons.graphic_eq_rounded, color: VibezzzTheme.violet, size: 28),
          SizedBox(height: 44),
          Icon(Icons.home_rounded, color: Colors.white),
          SizedBox(height: 28),
          Icon(Icons.people_outline, color: VibezzzTheme.muted),
          Spacer(),
          Padding(
              padding: EdgeInsets.only(bottom: 24),
              child: Icon(Icons.settings_outlined, color: VibezzzTheme.muted))
        ]),
      );
}

class _CreateRoomCard extends StatelessWidget {
  const _CreateRoomCard(
      {required this.nameController,
      required this.isPrivate,
      required this.onPrivateChanged,
      required this.onCreate,
      required this.busy});
  final TextEditingController nameController;
  final bool isPrivate;
  final ValueChanged<bool> onPrivateChanged;
  final VoidCallback onCreate;
  final bool busy;

  @override
  Widget build(BuildContext context) => _Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const _CardIcon(icon: Icons.add_to_queue_rounded),
          const SizedBox(height: 18),
          const Text('Create a room',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 7),
          const Text('Start a space and bring everyone in.',
              style: TextStyle(color: VibezzzTheme.muted)),
          const SizedBox(height: 20),
          TextField(
              controller: nameController,
              decoration:
                  const InputDecoration(hintText: 'Give your room a name')),
          Material(
            color: VibezzzTheme.surface,
            borderRadius: BorderRadius.circular(12),
            clipBehavior: Clip.antiAlias,
            child: SwitchListTile.adaptive(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              value: isPrivate,
              onChanged: onPrivateChanged,
              title: const Text('Private room', style: TextStyle(fontSize: 14)),
              activeColor: VibezzzTheme.violet,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                  onPressed: busy ? null : onCreate,
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: Text(busy ? 'Creating…' : 'Create room'),
                  style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16)))),
        ]),
      );
}

class _JoinRoomCard extends StatelessWidget {
  const _JoinRoomCard(
      {required this.controller, required this.onJoin, required this.busy});
  final TextEditingController controller;
  final VoidCallback onJoin;
  final bool busy;
  @override
  Widget build(BuildContext context) => _Panel(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const _CardIcon(icon: Icons.meeting_room_outlined),
        const SizedBox(height: 18),
        const Text('Join a room',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        const SizedBox(height: 7),
        const Text('Got an invite code? You know what to do.',
            style: TextStyle(color: VibezzzTheme.muted)),
        const SizedBox(height: 20),
        TextField(
            controller: controller,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
                hintText: 'Enter room code',
                prefixIcon: Icon(Icons.key_rounded))),
        const SizedBox(height: 16),
        SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
                onPressed: busy ? null : onJoin,
                icon: const Icon(Icons.login_rounded),
                label: Text(busy ? 'Joining…' : 'Join room'),
                style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    foregroundColor: VibezzzTheme.lavender,
                    side: const BorderSide(color: Color(0xFF51466F))))),
      ]));
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
          color: VibezzzTheme.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFF292538))),
      child: child);
}

class _CardIcon extends StatelessWidget {
  const _CardIcon({required this.icon});
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
          color: VibezzzTheme.violet.withValues(alpha: .14),
          borderRadius: BorderRadius.circular(14)),
      child: Icon(icon, color: VibezzzTheme.lavender));
}

class _FeatureChip extends StatelessWidget {
  const _FeatureChip({required this.icon, required this.label});
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
          color: VibezzzTheme.surface,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: const Color(0xFF292538))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 17, color: VibezzzTheme.lavender),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontSize: 13))
      ]));
}
