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
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      final user = auth.data;
      if (user == null) return const _Welcome();
      return FutureBuilder<DocumentSnapshot<Map<String,dynamic>>>(
        future: FirebaseFirestore.instance.collection('users').doc(user.uid).get(),
        builder: (context, profile) {
          if (profile.connectionState == ConnectionState.waiting) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) context.go(profile.data?.data()?['username'] == null ? '/username' : '/home');
          });
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        });
    });

}
class _Welcome extends StatelessWidget {
  const _Welcome();
  @override
  Widget build(BuildContext context) => Scaffold(body: SafeArea(child: Center(
    child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440),
      child: Padding(padding: const EdgeInsets.all(28), child: Column(
        mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(width: 76,height: 76,decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary,borderRadius: BorderRadius.circular(24)),
            child: const Icon(Icons.forum_rounded,color: Colors.white,size: 38)),
          const SizedBox(height: 24),
          Text('Your conversations, closer.',style: Theme.of(context).textTheme.headlineMedium,textAlign: TextAlign.center),
          const SizedBox(height: 28),
          SizedBox(width: double.infinity,child: FilledButton(
            onPressed: () => context.go('/login'),child: const Text('Log in'))),
          TextButton(onPressed: () => context.go('/signup'),child: const Text('Create account')),
        ])))));
}
