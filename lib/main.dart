import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data/repositories/solo_repository.dart';
import 'data/services/app_updater_service.dart';
import 'data/services/firebase_sync_service.dart';
import 'data/services/storage_service.dart';
import 'ui/core/theme.dart';
import 'ui/features/shell/main_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: SoloColors.obsidian,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  // Initialize Firebase cleanly (gracefully continues offline if unavailable in tests)
  try {
    await Firebase.initializeApp();
  } catch (_) {}

  final repo = SoloRepository(
    storage: StorageService(),
    updater: AppUpdaterService(),
    firebase: FirebaseSyncService(),
  )..init();

  runApp(SoloSystemApp(repo: repo));
}

class SoloSystemApp extends StatelessWidget {
  const SoloSystemApp({super.key, required this.repo});

  final SoloRepository repo;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Solo System',
      debugShowCheckedModeBanner: false,
      theme: buildSoloTheme(),
      home: MainShell(repo: repo),
    );
  }
}
