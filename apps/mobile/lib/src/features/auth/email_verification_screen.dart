import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({super.key});
  @override State<EmailVerificationScreen> createState() => _EmailVerificationScreenState();
}
class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  bool busy = false;
  String? message;
  Future<void> check() async {
    setState(() { busy = true; message = null; });
    try {
      final user = FirebaseAuth.instance.currentUser;
      await user?.reload();
      final refreshed = FirebaseAuth.instance.currentUser;
      await refreshed?.getIdToken(true);
      if (refreshed?.emailVerified == true) {
        if (mounted) context.go('/username');
      } else {
        setState(() => message = 'Email abhi verify nahi hui. Inbox aur spam folder check karein.');
      }
    } on FirebaseAuthException catch (e) {
      setState(() => message = e.message ?? 'Verification check nahi ho saka.');
    } finally { if (mounted) setState(() => busy = false); }
  }
  Future<void> resend() async {
    try {
      await FirebaseAuth.instance.currentUser?.sendEmailVerification();
      if (mounted) setState(() => message = 'Verification email dobara bhej di gayi.');
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => message = e.message ?? 'Email send nahi hui.');
    }
  }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Verify your email')),
    body: SafeArea(child: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: Padding(padding: const EdgeInsets.all(24), child: Column(
        mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.mark_email_read_outlined, size: 68),
          const SizedBox(height: 18),
          Text('Check your inbox', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 10),
          const Text('ChatNova ne aapke email par verification link bheja hai. Link open karne ke baad yahan wapas aayein.',
            textAlign: TextAlign.center),
          if (message != null) Padding(padding: const EdgeInsets.all(12), child: Text(message!, textAlign: TextAlign.center)),
          SizedBox(width: double.infinity, child: FilledButton(
            onPressed: busy ? null : check, child: Text(busy ? 'Checking…' : 'I have verified'))),
          TextButton(onPressed: resend, child: const Text('Resend email')),
          TextButton(onPressed: () async {
            await FirebaseAuth.instance.signOut();
            if (context.mounted) context.go('/');
          }, child: const Text('Sign out')),
        ],
      )),
    ))),
  );
}
