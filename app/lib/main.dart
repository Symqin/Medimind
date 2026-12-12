import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';
import 'screens/pairing_screen.dart';
import 'services/app_controller.dart';
import 'services/medimind_repository.dart';
import 'services/notification_service.dart';
import 'services/theme_controller.dart';
import 'theme/medimind_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final notificationService = NotificationService();
  await notificationService.init();

  final themeController = ThemeController();
  await themeController.load();

  var firebaseSiap = false;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    firebaseSiap = true;
  } catch (_) {
    // Proyek Firebase belum siap atau tidak didukung di platform ini.
    // Aplikasi otomatis berjalan dalam Mode Demo Lokal.
    firebaseSiap = false;
  }

  final repository = firebaseSiap
      ? FirebaseMediMindRepository(
          googleServerClientId:
              '1058959393151-lpj9sm6s1o5peo9dgksq8ia6ej2a0cnh.apps.googleusercontent.com',
        )
      : DemoMediMindRepository();

  runApp(
    MediMindApp(
      repository: repository,
      notificationService: notificationService,
      themeController: themeController,
    ),
  );
}

class MediMindApp extends StatefulWidget {
  const MediMindApp({
    super.key,
    required this.repository,
    required this.notificationService,
    this.themeController,
  });

  final MediMindRepository repository;
  final NotificationService notificationService;
  final ThemeController? themeController;

  @override
  State<MediMindApp> createState() => _MediMindAppState();
}

class _MediMindAppState extends State<MediMindApp> {
  late final AppController _controller;
  late final ThemeController _themeController;
  late final bool _ownsThemeController;

  @override
  void initState() {
    super.initState();
    _controller = AppController(
      repository: widget.repository,
      notificationService: widget.notificationService,
    );
    _ownsThemeController = widget.themeController == null;
    _themeController = widget.themeController ?? ThemeController();
  }

  @override
  void dispose() {
    _controller.dispose();
    if (_ownsThemeController) {
      _themeController.dispose();
    }
    widget.repository.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_controller, _themeController]),
      builder: (context, _) {
        Widget home;
        if (!_controller.isAuthReady) {
          home = const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        } else {
          final user = _controller.user;
          if (user == null) {
            home = AuthScreen(
              controller: _controller,
              themeController: _themeController,
            );
          } else if (user.primaryDeviceId == null) {
            home = PairingScreen(
              controller: _controller,
              themeController: _themeController,
            );
          } else {
            home = HomeShell(
              controller: _controller,
              themeController: _themeController,
            );
          }
        }

        return MaterialApp(
          title: 'MediMind',
          debugShowCheckedModeBanner: false,
          theme: MediMindTheme.light,
          darkTheme: MediMindTheme.dark,
          themeMode: _themeController.mode,
          home: home,
        );
      },
    );
  }
}
