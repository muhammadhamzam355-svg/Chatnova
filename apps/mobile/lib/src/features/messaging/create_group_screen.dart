import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'group_repository.dart';

class CreateGroupScreen extends StatefulWidget {
 const CreateGroupScreen({super.key});
 @override State<CreateGroupScreen> createState()=>_CreateGroupScreenState();
}
class _CreateGroupScreenState extends State<CreateGroupScreen>{
 final _name=TextEditingController(),_members=TextEditingController(),_description=TextEditingController();
 bool _busy=false;String? _error;
 @override void dispose(){_name.dispose();_members.dispose();_description.dispose();super.dispose();}
 Future<void> _create()async{
  final usernames=_members.text.split(',').map((v)=>v.trim().replaceFirst(RegExp(r'^@'),'').toLowerCase()).where((v)=>v.isNotEmpty).toSet().toList();
  if(_name.text.trim().length<2||usernames.isEmpty){setState(()=>_error='Group ka naam aur kam az kam ek username zaroori hai.');return;}
  setState(()=>_busy=true);
  try{
   final ids=<String>[];
   for(final username in usernames){
    final result=await FirebaseFirestore.instance.collection('publicProfiles').where('username',isEqualTo:username).limit(1).get();
    if(result.docs.isEmpty)throw StateError('Username @$username nahi mila.');
    ids.add(result.docs.first.id);
   }
   final id=await GroupRepository().createGroup(title:_name.text,memberIds:ids);
   if(!mounted)return;
   Navigator.of(context).pop(id);
  }catch(error){if(mounted)setState(()=>_error=error.toString().replaceFirst('Bad state: ',''));}
  finally{if(mounted)setState(()=>_busy=false);}
 }
 @override Widget build(BuildContext context)=>Scaffold(
  appBar:AppBar(title:const Text('Create group')),
  body:ListView(padding:const EdgeInsets.all(22),children:[
   Container(width:72,height:72,alignment:Alignment.center,decoration:BoxDecoration(color:AppTheme.brand.withValues(alpha:.1),borderRadius:BorderRadius.circular(22)),child:const Icon(Icons.groups_rounded,color:AppTheme.brand,size:36)),
   const SizedBox(height:22),
   TextField(controller:_name,maxLength:80,decoration:const InputDecoration(labelText:'Group name',hintText:'Friends, family, team...')),
   const SizedBox(height:12),
   TextField(controller:_members,maxLines:3,decoration:const InputDecoration(labelText:'Members usernames',hintText:'@username1, @username2')),
   const SizedBox(height:6),
   const Text('Comma-separated unique ChatNova usernames likhein.',style:TextStyle(color:AppTheme.muted,fontSize:12)),
   const SizedBox(height:18),
   if(_error!=null)Text(_error!,style:const TextStyle(color:Colors.red)),
   FilledButton(onPressed:_busy?null:_create,child:Text(_busy?'Creating…':'Create group')),
  ]),
 );
}
