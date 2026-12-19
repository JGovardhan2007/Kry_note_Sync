import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'client.dart';
import 'core/sync_theme.dart';
import 'features/landing/landing_screen.dart';
import 'features/room/attendee_lobby_screen.dart';
import 'features/room/host_dashboard_screen.dart';
import 'features/room/host_lobby_screen.dart';
import 'providers/room_provider.dart';
import 'widgets/animated_sync_background.dart';
import 'widgets/sync_logo.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeClient();
  runApp(const ProviderScope(child: SyncApp()));
}

ThemeData _buildTheme(Brightness brightness) {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF4F46E5),
      brightness: brightness,
    ),
  );
  return base.copyWith(
    textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme),
  );
}

class SyncApp extends ConsumerWidget {
  const SyncApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionAsync = ref.watch(roomSessionProvider);
    final room = sessionAsync.valueOrNull;

    Widget home;
    if (sessionAsync.isLoading && room == null && !sessionAsync.hasError) {
      home = const Scaffold(
        backgroundColor: SyncTheme.obsidian,
        body: AnimatedSyncBackground(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SyncLogo(width: 140, height: 72),
                SizedBox(height: 18),
                SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } else if (room == null) {
      final showDashboard = ref.watch(hostDashboardOpenProvider);
      home = showDashboard
          ? const HostDashboardScreen()
          : const LandingScreen();
    } else if (room.role == 'host' && room.hostToken != null) {
      home = HostLobbyScreen(room: room);
    } else {
      home = AttendeeLobbyScreen(room: room);
    }

    return MaterialApp(
      title: 'Sync',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      themeMode: ThemeMode.system,
      home: home,
    );
  }
}
