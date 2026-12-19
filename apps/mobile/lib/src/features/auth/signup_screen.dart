import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
class SignupScreen extends StatefulWidget { const SignupScreen({super.key}); @override State<SignupScreen> createState()=>_SignupScreenState(); }
class _SignupScreenState extends State<SignupScreen>{
 final email=TextEditingController(),password=TextEditingController(); bool busy=false; String? error;
 @override void dispose(){email.dispose();password.dispose();super.dispose();}
 Future<void> create()async{
  if(password.text.length<8){setState(()=>error='Password must be at least 8 characters.');return;}
  setState(() { busy=true; error=null; });
  try{final c=await FirebaseAuth.instance.createUserWithEmailAndPassword(email:email.text.trim(),password:password.text);await c.user?.sendEmailVerification();if(mounted)context.go('/username');}
  on FirebaseAuthException catch(e){setState(()=>error=e.message);}
  finally{if(mounted)setState(()=>busy=false);}
 }
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Create account')),
 body:SafeArea(child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:440),
 child:ListView(shrinkWrap:true,padding:const EdgeInsets.all(24),children:[
 Text('Join ChatNova',style:Theme.of(context).textTheme.headlineMedium),const SizedBox(height:24),
 TextField(controller:email,keyboardType:TextInputType.emailAddress,decoration:const InputDecoration(labelText:'Email address')),
 const SizedBox(height:14),TextField(controller:password,obscureText:true,decoration:const InputDecoration(labelText:'Password (8+ characters)')),
 if(error!=null)Text(error!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
 const SizedBox(height:16),FilledButton(onPressed:busy?null:create,child:Text(busy?'Creating…':'Create account')),
 ])))));
}
