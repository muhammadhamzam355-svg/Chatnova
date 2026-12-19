import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../theme/app_theme.dart';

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

class _Welcome extends StatefulWidget {
  const _Welcome();
  @override State<_Welcome> createState() => _WelcomeState();
}
class _WelcomeState extends State<_Welcome> {
  final _pages = PageController();
  int _index = 0;
  bool _seen = false, _ready = false;
  @override void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) setState(() { _seen = prefs.getBool('chatnova_onboarding_seen') ?? false; _ready = true; });
  }
  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('chatnova_onboarding_seen', true);
    if (mounted) setState(() => _seen = true);
  }
  @override void dispose() { _pages.dispose(); super.dispose(); }

  @override Widget build(BuildContext context) {
    if (!_ready) return const _Loading();
    if (_seen) return _welcomePage(context);
    const slides = [
      (Icons.forum_rounded, 'Stay connected\nwith everyone', 'Chat, call and share your moments with the people who matter.', Color(0xFF2588F4)),
      (Icons.shield_rounded, 'Your privacy\ncomes first', 'Your conversations belong to you. Manage your visibility and controls.', Color(0xFF6545E8)),
      (Icons.hub_rounded, 'More than a\nchat app', 'Discover communities, follow channels and share updates in one place.', Color(0xFF2E9DCC)),
    ];
    return Scaffold(body: SafeArea(child:Column(children:[
      Align(alignment:Alignment.topRight,child:TextButton(onPressed:_finish,child:const Text('Skip'))),
      Expanded(child:PageView.builder(controller:_pages,itemCount:slides.length,onPageChanged:(value)=>setState(()=>_index=value),itemBuilder:(context,index){
        final slide=slides[index];
        return Padding(padding:const EdgeInsets.symmetric(horizontal:30),child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
          Container(width:190,height:190,decoration:BoxDecoration(shape:BoxShape.circle,color:slide.$4.withValues(alpha:.10)),child:Center(child:Container(width:132,height:132,decoration:BoxDecoration(borderRadius:BorderRadius.circular(38),gradient:LinearGradient(colors:[slide.$4,AppTheme.brand])),child:Icon(slide.$1,color:Colors.white,size:68)))),
          const SizedBox(height:42),
          Text(slide.$2,textAlign:TextAlign.center,style:Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight:FontWeight.w900,letterSpacing:-.8)),
          const SizedBox(height:14),
          Text(slide.$3,textAlign:TextAlign.center,style:const TextStyle(color:AppTheme.muted,fontSize:14,height:1.6)),
        ]));
      })),
      Row(mainAxisAlignment:MainAxisAlignment.center,children:List.generate(3,(i)=>AnimatedContainer(duration:const Duration(milliseconds:180),margin:const EdgeInsets.symmetric(horizontal:4),width:i==_index?22:7,height:7,decoration:BoxDecoration(color:i==_index?AppTheme.brand:AppTheme.muted.withValues(alpha:.3),borderRadius:BorderRadius.circular(9))))),
      Padding(padding:const EdgeInsets.fromLTRB(24,22,24,28),child:SizedBox(width:double.infinity,child:FilledButton(
        onPressed:()=>_index==2?_finish():_pages.nextPage(duration:const Duration(milliseconds:260),curve:Curves.easeOut),
        child:Text(_index==2?'Get started':'Next')))),
    ])));
  }

  Widget _welcomePage(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: Padding(padding: const EdgeInsets.all(28), child: Column(
        mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(width: 88, height: 88, decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF169FF4), Color(0xFF6545E8)]),
            borderRadius: BorderRadius.circular(28),
            boxShadow: const [BoxShadow(color: Color(0x336045EC), blurRadius: 26, offset: Offset(0, 12))]),
            child: const Icon(Icons.forum_rounded, color: Colors.white, size: 46)),
          const SizedBox(height: 26),
          Text('ChatNova', style: Theme.of(context).textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          Text('Connect • Chat • Share • Belong', style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
          const SizedBox(height: 34),
          SizedBox(width: double.infinity, child: FilledButton(onPressed: () => context.go('/login'), child: const Text('Log in'))),
          TextButton(onPressed: () => context.go('/signup'), child: const Text('Create account')),
        ],
      )),
    ))),
  );
}
