import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/home/home_screen.dart';
import '../features/rooms/room_screen.dart';
import '../core/theme/vibezzz_theme.dart';

final _router = GoRouter(
  routes: [
    GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
    GoRoute(
      path: '/room/:roomId',
      builder: (context, state) => RoomScreen(roomId: state.pathParameters['roomId']!),
    ),
  ],
);

class VibezzzApp extends StatelessWidget {
  const VibezzzApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Vibezzz',
      debugShowCheckedModeBanner: false,
      theme: VibezzzTheme.dark,
      routerConfig: _router,
    );
  }
}
