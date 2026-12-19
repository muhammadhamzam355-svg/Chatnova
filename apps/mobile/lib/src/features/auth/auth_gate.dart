import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: FirebaseAuth.instance.authStateChanges(),
    builder: (context, auth) {
      if (auth.connectionState == ConnectionState.waiting) {
        return const _Loading();
      }
      final user = auth.data;
      if (user == null) return const _Welcome();
      if (!user.emailVerified && user.providerData.every((p) => p.providerId == 'password')) {
        return const _RouteTo(path: '/verify-email');
      }
      return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        future: FirebaseFirestore.instance.collection('users').doc(user.uid).get(),
        builder: (context, profile) {
          if (profile.connectionState == ConnectionState.waiting) return const _Loading();
          if (profile.hasError) return _Problem(onRetry: () => context.go('/'));
          final hasUsername = profile.data?.data()?['username'] != null;
          return _RouteTo(path: hasUsername ? '/home' : '/username');
        },
      );
    },
  );
}

class _RouteTo extends StatelessWidget {
  const _RouteTo({required this.path});
  final String path;
  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) context.go(path);
    });
    return const _Loading();
  }
}

class _Loading extends StatelessWidget {
  const _Loading();
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Container(
      decoration: const BoxDecoration(gradient: LinearGradient(
        begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0xFFF4F7FF), Color(0xFFEDEBFF), Color(0xFFF9F8FF)],
      )),
      child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 88, height: 88, decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF169FF4), Color(0xFF6545E8)]),
          borderRadius: BorderRadius.circular(28),
          boxShadow: [BoxShadow(color: Color(0x336045EC), blurRadius: 26, offset: Offset(0, 12))],
        ), child: const Icon(Icons.forum_rounded, color: Colors.white, size: 46)),
        const SizedBox(height: 18),
        const Text('ChatNova', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: -1.2)),
        const SizedBox(height: 8),
        const Text('Connect • Chat • Share • Belong', style: TextStyle(fontSize: 12, color: Color(0xFF77788D))),
        const SizedBox(height: 28),
        const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Color(0xFF6048EC))),
      ])),
    ),
  );
}

class _Problem extends StatelessWidget {
  const _Problem({required this.onRetry});
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Scaffold(body: Center(child: Column(
    mainAxisSize: MainAxisSize.min, children: [
      const Text('Could not load your profile. Check your connection.'),
      const SizedBox(height: 12), FilledButton(onPressed: onRetry, child: const Text('Retry')),
    ],
  )));
}

class _Welcome extends StatelessWidget {
  const _Welcome();
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: Padding(padding: const EdgeInsets.all(28), child: Column(
        mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(width: 82, height: 82, decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF7778F5), Color(0xFF4B4DCB)]),
            borderRadius: BorderRadius.circular(26)),
            child: const Icon(Icons.forum_rounded, color: Colors.white, size: 42)),
          const SizedBox(height: 26),
          Text('ChatNova', style: Theme.of(context).textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Text('Your conversations, closer.', style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center),
          const SizedBox(height: 34),
          SizedBox(width: double.infinity, child: FilledButton(
            onPressed: () => context.go('/login'), child: const Text('Log in'))),
          TextButton(onPressed: () => context.go('/signup'), child: const Text('Create account')),
        ],
      )),
    )),
  );
}
