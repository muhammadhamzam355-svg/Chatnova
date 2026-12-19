import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
class UsernameScreen extends StatefulWidget{const UsernameScreen({super.key});@override State<UsernameScreen> createState()=>_UsernameScreenState();}
class _UsernameScreenState extends State<UsernameScreen>{
 final name=TextEditingController();bool busy=false;String? message;
 @override void dispose(){name.dispose();super.dispose();}
 Future<void> reserve()async{
  final value=name.text.trim().toLowerCase().replaceAll('@','');
  if(!RegExp(r'^[a-z0-9_]{3,20}$').hasMatch(value)){setState(()=>message='Use 3–20 letters, numbers or underscores.');return;}
  final user=FirebaseAuth.instance.currentUser;if(user==null)return;
  setState(() { busy=true; message=null; });
  try{
   final db=FirebaseFirestore.instance;
   final usernameRef=db.collection('usernames').doc(value);
   final userRef=db.collection('users').doc(user.uid);
   await db.runTransaction((tx)async{
    final existing=await tx.get(usernameRef);if(existing.exists)throw StateError('Username already taken.');
    tx.set(usernameRef,{'uid':user.uid,'createdAt':FieldValue.serverTimestamp()});
    tx.set(userRef,{'uid':user.uid,'username':value,'email':user.email,'displayName':user.displayName??'','photoUrl':user.photoURL,'bio':'','createdAt':FieldValue.serverTimestamp()},SetOptions(merge:true));
   });
   if(mounted)context.go('/home');
  }catch(e){setState(()=>message=e.toString().replaceFirst('Bad state: ',''));}
  finally{if(mounted)setState(()=>busy=false);}
 }
 @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Choose username')),
 body:SafeArea(child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:440),
 child:Padding(padding:const EdgeInsets.all(24),child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
 Text('Your unique identity',style:Theme.of(context).textTheme.headlineSmall),const SizedBox(height:18),
 TextField(controller:name,decoration:const InputDecoration(prefixText:'@',labelText:'Username')),
 if(message!=null)Text(message!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
 const SizedBox(height:18),SizedBox(width:double.infinity,child:FilledButton(onPressed:busy?null:reserve,child:Text(busy?'Checking…':'Continue'))),
 ]))))));
}
