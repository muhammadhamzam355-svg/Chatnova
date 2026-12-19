import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override State<LoginScreen> createState() => _LoginScreenState();
}
class _LoginScreenState extends State<LoginScreen> {
  final email=TextEditingController(), password=TextEditingController();
  bool busy=false; String? error;
  @override void dispose(){email.dispose();password.dispose();super.dispose();}
  Future<void> login() async {
    setState(()=>{busy=true,error=null});
    try { await FirebaseAuth.instance.signInWithEmailAndPassword(email:email.text.trim(),password:password.text); if(mounted) context.go('/'); }
    on FirebaseAuthException catch(e){setState(()=>error=e.message);}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> reset() async {
    if(email.text.trim().isEmpty){setState(()=>error='Enter your email first.');return;}
    try{await FirebaseAuth.instance.sendPasswordResetEmail(email:email.text.trim());if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Reset email sent.')));}
    on FirebaseAuthException catch(e){setState(()=>error=e.message);}
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Log in')),
    body:SafeArea(child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:440),
      child:ListView(shrinkWrap:true,padding:const EdgeInsets.all(24),children:[
        Text('Welcome back',style:Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height:24),
        TextField(controller:email,keyboardType:TextInputType.emailAddress,decoration:const InputDecoration(labelText:'Email')),
        const SizedBox(height:14),
        TextField(controller:password,obscureText:true,decoration:const InputDecoration(labelText:'Password')),
        Align(alignment:Alignment.centerRight,child:TextButton(onPressed:reset,child:const Text('Forgot password?'))),
        if(error!=null)Text(error!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
        FilledButton(onPressed:busy?null:login,child:Text(busy?'Please wait…':'Continue')),
        TextButton(onPressed:()=>context.go('/signup'),child:const Text('Create an account')),
      ])))));
}
