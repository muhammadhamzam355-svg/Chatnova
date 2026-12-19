import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../theme/app_theme.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  @override Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final greeting = user?.displayName == null ? 'Welcome' : 'Welcome, ${user!.displayName!}';
    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          Container(width: 34, height: 34, decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary,
            borderRadius: BorderRadius.circular(11)),
            child: const Icon(Icons.forum_rounded, color: Colors.white, size: 19)),
          const SizedBox(width: 10),
          const Text('ChatNova', style: TextStyle(fontWeight: FontWeight.w800)),
        ]),
        actions: [
          IconButton(tooltip: 'Toggle theme', onPressed: () {
            AppTheme.mode.value = Theme.of(context).brightness == Brightness.dark
                ? ThemeMode.light : ThemeMode.dark;
          }, icon: const Icon(Icons.contrast_rounded)),
          IconButton(tooltip: 'Profile', onPressed: () => context.push('/profile'),
            icon: const Icon(Icons.account_circle_outlined)),
        ],
      ),
      body: SafeArea(child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Padding(padding: const EdgeInsets.all(24), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(greeting, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(user?.email ?? ''),
            const Expanded(child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.forum_outlined, size: 66),
              SizedBox(height: 14),
              Text('Your chats start here', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              SizedBox(height: 6),
              Text('Messaging features are planned for Phase 2.', textAlign: TextAlign.center),
            ]))),
          ],
        )),
      ))),
    );
  }
}
