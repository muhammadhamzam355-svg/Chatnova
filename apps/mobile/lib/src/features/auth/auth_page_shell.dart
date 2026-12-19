import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class AuthPageShell extends StatelessWidget {
  const AuthPageShell({required this.title, required this.subtitle, required this.child, super.key});
  final String title, subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(children: [
      Positioned(top: -100, right: -70, child: _Glow(color: const Color(0x332588F4), size: 260)),
      Positioned(bottom: -120, left: -90, child: _Glow(color: const Color(0x226545E8), size: 300)),
      SafeArea(child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: ListView(padding: const EdgeInsets.fromLTRB(26, 22, 26, 30), shrinkWrap: true, children: [
          Row(children: [
            Container(width: 48, height: 48, decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(colors: [AppTheme.brandBlue, AppTheme.brand]),
            ), child: const Icon(Icons.forum_rounded, color: Colors.white, size: 27)),
            const SizedBox(width: 12),
            const Text('Chat', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900, letterSpacing: -1)),
            const Text('Nova', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: AppTheme.brand, letterSpacing: -1)),
          ]),
          const SizedBox(height: 38),
          Text(title, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -1)),
          const SizedBox(height: 9),
          Text(subtitle, style: const TextStyle(color: AppTheme.muted, height: 1.5)),
          const SizedBox(height: 28),
          child,
          const SizedBox(height: 24),
          const Center(child: Text('Connect • Chat • Share • Belong', style: TextStyle(color: AppTheme.muted, fontSize: 11))),
        ]),
      ))),
    ]),
  );
}

class AuthField extends StatelessWidget {
  const AuthField({required this.controller, required this.label, required this.icon, this.obscure = false, this.keyboardType, this.autofillHints, super.key});
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool obscure;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller, obscureText: obscure, keyboardType: keyboardType, autofillHints: autofillHints,
    decoration: InputDecoration(prefixIcon: Icon(icon, color: AppTheme.muted), hintText: label),
  );
}

class _Glow extends StatelessWidget {
  const _Glow({required this.color, required this.size});
  final Color color; final double size;
  @override Widget build(BuildContext context) => IgnorePointer(child: Container(
    width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, color: color,
      boxShadow: [BoxShadow(color: color, blurRadius: 90, spreadRadius: 25)]),
  ));
}
