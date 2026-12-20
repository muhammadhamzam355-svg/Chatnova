import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'features/auth/auth_gate.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/signup_screen.dart';
import 'features/auth/email_verification_screen.dart';
import 'features/profile/username_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/profile/settings_screen.dart';
import 'features/profile/privacy_settings_screen.dart';
import 'features/notifications/notification_settings_screen.dart';
import 'features/home/home_screen.dart';
import 'theme/app_theme.dart';

final router = GoRouter(initialLocation: '/', routes: [
  GoRoute(path: '/', builder: (_, __) => const AuthGate()),
  GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
  GoRoute(path: '/signup', builder: (_, __) => const SignupScreen()),
  GoRoute(path: '/verify-email', builder: (_, __) => const EmailVerificationScreen()),
  GoRoute(path: '/username', builder: (_, __) => const UsernameScreen()),
  GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
  GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
  GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
  GoRoute(path: '/privacy', builder: (_, __) => const PrivacySettingsScreen()),
  GoRoute(path: '/notifications', builder: (_, __) => const NotificationSettingsScreen()),
]);

class ChatNovaApp extends StatelessWidget {
  const ChatNovaApp({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ThemeMode>(
    valueListenable: AppTheme.mode,
    builder: (context, mode, _) => MaterialApp.router(
      title: 'ChatNova',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: mode,
      routerConfig: router,
    ),
  );
}
