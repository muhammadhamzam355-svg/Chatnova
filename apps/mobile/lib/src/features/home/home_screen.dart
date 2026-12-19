import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
class HomeScreen extends StatelessWidget{const HomeScreen({super.key});
 @override Widget build(BuildContext context){final user=FirebaseAuth.instance.currentUser;
 return Scaffold(appBar:AppBar(title:const Text('ChatNova'),actions:[IconButton(onPressed:()=>FirebaseAuth.instance.signOut(),icon:const Icon(Icons.logout),tooltip:'Sign out')]),
 body:SafeArea(child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:720),
 child:Padding(padding:const EdgeInsets.all(24),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
 Text('Welcome to ChatNova',style:Theme.of(context).textTheme.headlineMedium),
 Text(user?.email??''),const Expanded(child:Center(child:Column(mainAxisSize:MainAxisSize.min,children:[
 Icon(Icons.forum_outlined,size:64),SizedBox(height:12),Text('Your conversations will appear here in Phase 2.')
 ])))
 ])))));}}
