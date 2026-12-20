import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'auth_service.dart';
import 'auth_page_shell.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});
  @override State<SignupScreen> createState() => _SignupScreenState();
}
class _SignupScreenState extends State<SignupScreen> {
  final name = TextEditingController(), email = TextEditingController(), password = TextEditingController();
  bool busy = false, hidePassword = true;
  String? error;
  @override void dispose() { name.dispose(); email.dispose(); password.dispose(); super.dispose(); }

  Future<void> create() async {
    if (name.text.trim().isEmpty || email.text.trim().isEmpty) { setState(() => error = 'Name aur email enter karein.'); return; }
    if (password.text.length < 8) { setState(() => error = 'Password kam az kam 8 characters ka hona chahiye.'); return; }
    setState(() { busy = true; error = null; });
    try {
      final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email.text.trim(), password: password.text);
      await credential.user?.updateDisplayName(name.text.trim());
      await credential.user?.sendEmailVerification();
      if (mounted) context.go('/verify-email');
    } on FirebaseAuthException catch (e) { if (mounted) setState(() => error = e.message ?? 'Account create nahi ho saka.'); }
    finally { if (mounted) setState(() => busy = false); }
  }

  Future<void> google() async {
    setState(() { busy = true; error = null; });
    try { await AuthService.instance.signInWithGoogle(); if (mounted) context.go('/'); }
    on FirebaseAuthException catch (e) { if (mounted) setState(() => error = e.message ?? 'Google sign-in nahi ho saka.'); }
    catch (e) { if (mounted) setState(() => error = 'Google sign-in unavailable: $e'); }
    finally { if (mounted) setState(() => busy = false); }
  }

  @override Widget build(BuildContext context) => AuthPageShell(
    title: 'Create your account', subtitle: 'ChatNova par apna account banayein aur connect hona shuru karein.',
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AuthField(controller: name, label: 'Full name', icon: Icons.person_outline_rounded, autofillHints: const [AutofillHints.name]),
      const SizedBox(height: 14),
      AuthField(controller: email, label: 'Email address', icon: Icons.mail_outline_rounded,
        keyboardType: TextInputType.emailAddress, autofillHints: const [AutofillHints.email]),
      const SizedBox(height: 14),
      TextField(controller: password, obscureText: hidePassword, autofillHints: const [AutofillHints.newPassword],
        decoration: InputDecoration(prefixIcon: const Icon(Icons.lock_outline_rounded), hintText: 'Password (8+ characters)',
          suffixIcon: IconButton(onPressed: () => setState(() => hidePassword = !hidePassword),
            icon: Icon(hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined)))),
      const SizedBox(height: 10),
      const Text('By creating an account, you agree to our Terms and Privacy Policy.', style: TextStyle(color: Color(0xFF85889A), fontSize: 11, height: 1.5)),
      if (error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
      const SizedBox(height: 18),
      SizedBox(height: 54, child: FilledButton(onPressed: busy ? null : create,
        child: Text(busy ? 'Creating account…' : 'Create account', style: const TextStyle(fontWeight: FontWeight.w800)))),
      const SizedBox(height: 14),
      OutlinedButton.icon(onPressed: busy ? null : google, icon: const Icon(Icons.g_mobiledata_rounded, size: 27), label: const Text('Sign up with Google')),
      Center(child: Wrap(alignment: WrapAlignment.center, children: [
        const Text('Already have an account? '),
        TextButton(onPressed: () => context.go('/login'), child: const Text('Log in')),
      ])),
    ]),
  );
}
