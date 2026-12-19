import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

/// Local-only preview account. It never creates a Firebase user or calls an API.
class DemoModeApp extends StatelessWidget {
  const DemoModeApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'ChatNova Demo',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6048EC))),
    home: const DemoLoginScreen(),
  );
}

class DemoLoginScreen extends StatefulWidget {
  const DemoLoginScreen({super.key});
  @override State<DemoLoginScreen> createState() => _DemoLoginScreenState();
}

class _DemoLoginScreenState extends State<DemoLoginScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool busy = false, obscure = true;
  String? error;
  @override void dispose() { email.dispose(); password.dispose(); super.dispose(); }
  void login() {
    if (!kDebugMode) { setState(() => error = 'Demo account sirf debug/testing build mein available hai.'); return; }
    setState(() { busy = true; error = null; });
    final valid = email.text.trim().toLowerCase() == 'unknown@gmail.com' && password.text == 'freeaccount';
    if (valid) {
      Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => const DemoHomeScreen()));
    } else {
      setState(() { busy = false; error = 'Email ya password sahi nahi hai.'; });
    }
  }
  @override Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440),
      child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(26), children: [
        const SizedBox(height: 45),
        const Icon(Icons.forum_rounded, size: 64, color: Color(0xFF6048EC)),
        const SizedBox(height: 18),
        Text('ChatNova Demo', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        const Text('API ke baghair local testing account', textAlign: TextAlign.center),
        const SizedBox(height: 32),
        TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.email_outlined))),
        const SizedBox(height: 14),
        TextField(controller: password, obscureText: obscure, decoration: InputDecoration(labelText: 'Password', prefixIcon: const Icon(Icons.lock_outline), suffixIcon: IconButton(onPressed: () => setState(() => obscure = !obscure), icon: Icon(obscure ? Icons.visibility : Icons.visibility_off)))),
        if (error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
        const SizedBox(height: 20),
        SizedBox(height: 50, child: FilledButton(onPressed: busy ? null : login, child: const Text('Sign in to demo'))),
        const SizedBox(height: 18),
        const Card(child: Padding(padding: EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Testing credentials', style: TextStyle(fontWeight: FontWeight.w800)),
          SizedBox(height: 8),
          SelectableText('Email: unknown@gmail.com\nPassword: freeaccount'),
        ]))),
        const SizedBox(height: 14),
        const Text('Demo mode uses sample content only. Messages, calls, uploads and accounts are not connected to real users or cloud services.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.grey)),
      ]),
    ))),
  );
}

class DemoHomeScreen extends StatefulWidget {
  const DemoHomeScreen({super.key});
  @override State<DemoHomeScreen> createState() => _DemoHomeScreenState();
}
class _DemoHomeScreenState extends State<DemoHomeScreen> {
  int tab = 0;
  static const names = ['Ayesha Khan', 'Friends Group', 'Tech Lovers', 'Ali Raza'];
  static const messages = ['Typing…', 'Nice! 😂', 'New update is amazing!', 'Voice message'];
  @override Widget build(BuildContext context) {
    final titles = ['Chats', 'Updates', 'Communities', 'Calls', 'Profile'];
    return Scaffold(
      appBar: AppBar(title: Text(titles[tab]), actions: [if (tab == 0) IconButton(onPressed: () {}, icon: const Icon(Icons.search)), const Padding(padding: EdgeInsets.only(right: 12), child: Icon(Icons.cloud_off_outlined))]),
      body: tab == 0 ? ListView(padding: const EdgeInsets.all(16), children: [
        Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), gradient: const LinearGradient(colors: [Color(0xFF2588F4), Color(0xFF6545E8)])), child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Your people, one place.', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)), SizedBox(height: 5), Text('Connect • Chat • Share • Belong', style: TextStyle(color: Colors.white70))])),
        const SizedBox(height: 18), const Text('Sample conversations', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        for (var i = 0; i < names.length; i++) ListTile(leading: CircleAvatar(child: Text(names[i].substring(0, 1))), title: Text(names[i]), subtitle: Text(messages[i]), trailing: const Text('Demo')),
      ]) : Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon([Icons.chat_bubble_outline, Icons.auto_awesome, Icons.groups_outlined, Icons.call_outlined, Icons.person_outline][tab], size: 54, color: const Color(0xFF6048EC)),
        const SizedBox(height: 14), Text(titles[tab], style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8), const Text('Demo preview — sample data only. Cloud features activate after Firebase setup.', textAlign: TextAlign.center),
        if (tab == 4) const Padding(padding: EdgeInsets.only(top: 16), child: Text('unknown@gmail.com')),
      ]))),
      bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: (v) => setState(() => tab = v), destinations: const [
        NavigationDestination(icon: Icon(Icons.chat_bubble_outline), label: 'Chats'),
        NavigationDestination(icon: Icon(Icons.auto_awesome_outlined), label: 'Updates'),
        NavigationDestination(icon: Icon(Icons.groups_outlined), label: 'Communities'),
        NavigationDestination(icon: Icon(Icons.call_outlined), label: 'Calls'),
        NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
      ]),
      floatingActionButton: tab == 4 ? FloatingActionButton.extended(onPressed: () => Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute<void>(builder: (_) => const DemoLoginScreen()), (_) => false), icon: const Icon(Icons.logout), label: const Text('Sign out')) : null,
    );
  }
}
