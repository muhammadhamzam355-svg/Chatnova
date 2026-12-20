import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'auth_service.dart';
import 'demo_mode.dart';
import 'auth_page_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override State<LoginScreen> createState() => _LoginScreenState();
}
class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController(), password = TextEditingController();
  bool busy = false, hidePassword = true;
  String? error;
  @override void dispose() { email.dispose(); password.dispose(); super.dispose(); }

  Future<void> login() async {
    if (email.text.trim().isEmpty || password.text.isEmpty) { setState(() => error = 'Email aur password enter karein.'); return; }
    setState(() { busy = true; error = null; });
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(email: email.text.trim(), password: password.text);
      if (mounted) context.go('/');
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => error = e.message ?? 'Login nahi ho saka.');
    } finally { if (mounted) setState(() => busy = false); }
  }

  Future<void> google() async {
    setState(() { busy = true; error = null; });
    try { await AuthService.instance.signInWithGoogle(); if (mounted) context.go('/'); }
    on FirebaseAuthException catch (e) { if (mounted) setState(() => error = e.message ?? 'Google sign-in nahi ho saka.'); }
    catch (e) { if (mounted) setState(() => error = 'Google sign-in unavailable: $e'); }
    finally { if (mounted) setState(() => busy = false); }
  }

  Future<void> reset() async {
    if (email.text.trim().isEmpty) { setState(() => error = 'Password reset ke liye pehle email enter karein.'); return; }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email.text.trim());
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password reset email bhej di gayi.')));
    } on FirebaseAuthException catch (e) { if (mounted) setState(() => error = e.message); }
  }

  @override Widget build(BuildContext context) => AuthPageShell(
    title: 'Welcome back', subtitle: 'Apni community se dobara connect karein.',
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AuthField(controller: email, label: 'Email address', icon: Icons.mail_outline_rounded,
        keyboardType: TextInputType.emailAddress, autofillHints: const [AutofillHints.email]),
      const SizedBox(height: 14),
      TextField(controller: password, obscureText: hidePassword, autofillHints: const [AutofillHints.password],
        decoration: InputDecoration(prefixIcon: const Icon(Icons.lock_outline_rounded), hintText: 'Password',
          suffixIcon: IconButton(onPressed: () => setState(() => hidePassword = !hidePassword),
            icon: Icon(hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined)))),
      Align(alignment: Alignment.centerRight, child: TextButton(onPressed: reset, child: const Text('Forgot password?'))),
      if (error != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
      SizedBox(height: 54, child: FilledButton(onPressed: busy ? null : login,
        child: Text(busy ? 'Please wait…' : 'Log in', style: const TextStyle(fontWeight: FontWeight.w800)))),
      const SizedBox(height: 16),
      Row(children: [const Expanded(child: Divider()), Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('OR', style: TextStyle(color: Theme.of(context).hintColor, fontSize: 11))), const Expanded(child: Divider())]),
      const SizedBox(height: 16),
      OutlinedButton.icon(onPressed: busy ? null : google, icon: const Icon(Icons.g_mobiledata_rounded, size: 27), label: const Text('Continue with Google')),
      const SizedBox(height: 18),
      Center(child: Wrap(alignment: WrapAlignment.center, children: [
        const Text("Don't have an account? "),
        TextButton(onPressed: () => context.go('/signup'), child: const Text('Create account')),
      ])),
      if (kDebugMode) OutlinedButton.icon(onPressed: busy ? null : () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const DemoModeApp())),
        icon: const Icon(Icons.science_outlined), label: const Text('Try local demo')),
    ]),
  );
}
