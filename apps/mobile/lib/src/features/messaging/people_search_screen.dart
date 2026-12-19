import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'chat_repository.dart';
import 'conversation_screen.dart';

class PeopleSearchScreen extends StatefulWidget {
  const PeopleSearchScreen({super.key});
  @override State<PeopleSearchScreen> createState() => _PeopleSearchScreenState();
}
class _PeopleSearchScreenState extends State<PeopleSearchScreen> {
  final _controller = TextEditingController();
  bool _busy = false;
  @override void dispose() { _controller.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Find people')),
    body: Column(children: [
      Padding(padding: const EdgeInsets.all(16), child: TextField(
        controller: _controller, autofocus: true, onChanged: (_) => setState(() {}),
        decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search by username'))),
      Expanded(child: _controller.text.trim().isEmpty
        ? const Center(child: Text('Enter a username to find people.'))
        : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('publicProfiles').orderBy('username')
            .startAt([_controller.text.trim().toLowerCase()])
            .endAt(['${_controller.text.trim().toLowerCase()}\uf8ff']).limit(30).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return const Center(child: Text('Could not search users right now.'));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final uid = FirebaseAuth.instance.currentUser?.uid;
            final docs = snapshot.data!.docs.where((doc) => doc.id != uid).toList();
            if (docs.isEmpty) return const Center(child: Text('No users found.'));
            return ListView.builder(itemCount: docs.length, itemBuilder: (context, index) {
              final doc = docs[index], data = doc.data();
              final name = (data['displayName'] as String?) ?? (data['username'] as String?) ?? 'ChatNova user';
              final username = (data['username'] as String?) ?? '';
              final initial = name.isEmpty ? 'C' : name.substring(0, 1).toUpperCase();
              return ListTile(
                leading: CircleAvatar(backgroundColor: AppTheme.brand.withValues(alpha: .12),
                  child: Text(initial, style: const TextStyle(color: AppTheme.brand))),
                title: Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('@$username'),
                trailing: _busy ? const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2))
                  : const Icon(Icons.chat_bubble_outline, color: AppTheme.brand),
                onTap: _busy ? null : () async {
                  setState(() => _busy = true);
                  try {
                    final id = await ChatRepository().openDirectConversation(doc.id);
                    if (!context.mounted) return;
                    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) =>
                      ConversationScreen(name: name, initials: initial, color: AppTheme.brand, conversationId: id, peerUid: doc.id)));
                  } catch (_) {
                    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Unable to start this conversation.')));
                  } finally { if (mounted) setState(() => _busy = false); }
                });
            });
          })),
    ]),
  );
}
