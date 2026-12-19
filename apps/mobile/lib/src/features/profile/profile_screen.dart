import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Scaffold(body: Center(child: Text('Not signed in')));
    return Scaffold(
      appBar: AppBar(title: const Text('Your profile')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots(),
        builder: (context, snapshot) {
          final data = snapshot.data?.data() ?? {};
          final displayName = data['displayName'] as String? ?? user.displayName ?? 'ChatNova user';
          final username = data['username'] as String? ?? '';
          return ListView(padding: const EdgeInsets.all(24), children: [
            CircleAvatar(radius: 38, child: Text(displayName.characters.first.toUpperCase())),
            const SizedBox(height: 16),
            Text(displayName, style: Theme.of(context).textTheme.headlineSmall),
            Text('@$username'),
            const SizedBox(height: 20),
            ListTile(leading: const Icon(Icons.email_outlined), title: Text(user.email ?? '')),
            ListTile(leading: const Icon(Icons.info_outline), title: Text(data['bio'] as String? ?? 'No bio yet')),
            OutlinedButton.icon(
              onPressed: () => FirebaseAuth.instance.signOut(),
              icon: const Icon(Icons.logout), label: const Text('Sign out')),
          ]);
        },
      ),
    );
  }
}
