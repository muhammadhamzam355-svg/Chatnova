import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'src/app.dart';
import 'src/features/auth/demo_mode.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp();
    if (const bool.fromEnvironment('CHATNOVA_ENABLE_APP_CHECK')) {
      try {
        await FirebaseAppCheck.instance.activate(
          androidProvider: AndroidProvider.playIntegrity,
        );
      } catch (error, stackTrace) {
        debugPrint('ChatNova App Check activation failed: $error');
        debugPrintStack(stackTrace: stackTrace);
      }
    }
    runApp(const ProviderScope(child: ChatNovaApp()));
  } catch (error, stackTrace) {
    debugPrint('ChatNova Firebase bootstrap failed: $error');
    debugPrintStack(stackTrace: stackTrace);
    runApp(kDebugMode ? const DemoModeApp() : FirebaseSetupApp(error: error));
  }
}

/// A deliberate setup screen is safer than allowing Firebase singleton access
/// to fail later inside authentication and repository widgets. It also keeps
/// the app launchable before project-specific Firebase files are supplied.
class FirebaseSetupApp extends StatelessWidget {
  const FirebaseSetupApp({required this.error, super.key});

  final Object error;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'ChatNova setup',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6048EC)),
        ),
        home: Scaffold(
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.cloud_off_rounded, size: 54),
                      const SizedBox(height: 20),
                      const Text(
                        'ChatNova needs Firebase setup',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'The app code is ready to connect, but this build does not '
                        'yet include the Firebase project configuration. Add the '
                        'Android Firebase configuration and rebuild to enable '
                        'authentication, chat sync and notifications.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 18),
                      SelectableText(
                        error.toString(),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
