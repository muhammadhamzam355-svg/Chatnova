import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override State<ProfileScreen> createState() => _ProfileScreenState();
}
class _ProfileScreenState extends State<ProfileScreen> {
  final displayName = TextEditingController();
  final bio = TextEditingController();
  bool saving = false;
  String? error;
  @override void dispose() { displayName.dispose(); bio.dispose(); super.dispose(); }

  Future<void> save(String uid) async {
    if (displayName.text.trim().isEmpty || displayName.text.trim().length > 40 || bio.text.length > 160) {
      setState(() => error = 'Name 1–40 characters aur bio maximum 160 characters honi chahiye.');
      return;
    }
    setState(() { saving = true; error = null; });
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'displayName': displayName.text.trim(),
        'bio': bio.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await FirebaseFirestore.instance.collection('publicProfiles').doc(uid).set({
        'displayName': displayName.text.trim(), 'bio': bio.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await FirebaseAuth.instance.currentUser?.updateDisplayName(displayName.text.trim());
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated.')));
    } on FirebaseException catch (e) {
      setState(() => error = e.message ?? 'Profile save nahi ho saka.');
    } finally { if (mounted) setState(() => saving = false); }
  }

  @override Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Scaffold(body: Center(child: Text('Not signed in')));
    return Scaffold(
      appBar: AppBar(title: const Text('Your profile')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots(),
        builder: (context, snapshot) {
          final data = snapshot.data?.data() ?? {};
          final currentName = data['displayName'] as String? ?? user.displayName ?? '';
          final currentBio = data['bio'] as String? ?? '';
          if (!displayName.text.isNotEmpty) displayName.text = currentName;
          if (!bio.text.isNotEmpty) bio.text = currentBio;
          return SafeArea(child: Center(child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(padding: const EdgeInsets.all(24), children: [
              Center(child: CircleAvatar(radius: 42, child: Text(
                (currentName.isEmpty ? 'C' : currentName.characters.first).toUpperCase(),
                style: const TextStyle(fontSize: 28)))),
              const SizedBox(height: 22),
              TextField(controller: displayName, maxLength: 40, decoration: const InputDecoration(labelText: 'Display name')),
              const SizedBox(height: 14),
              TextField(controller: bio, maxLength: 160, minLines: 2, maxLines: 4,
                decoration: const InputDecoration(labelText: 'About you')),
              ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.alternate_email),
                title: Text('@${data['username'] ?? ''}')),
              ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.email_outlined),
                title: Text(user.email ?? '')),
              if (error != null) Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              const SizedBox(height: 12),
              FilledButton(onPressed: saving ? null : () => save(user.uid),
                child: Text(saving ? 'Saving…' : 'Save profile')),
              OutlinedButton.icon(onPressed: () async {
                await FirebaseAuth.instance.signOut();
                if (context.mounted) context.go('/');
              }, icon: const Icon(Icons.logout), label: const Text('Sign out')),
            ]),
          )));
        },
      ),
    );
  }
}
