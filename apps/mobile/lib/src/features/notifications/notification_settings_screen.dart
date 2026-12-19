import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'device_registration.dart';

class NotificationSettingsScreen extends StatefulWidget {
 const NotificationSettingsScreen({super.key});
 @override State<NotificationSettingsScreen> createState()=>_NotificationSettingsScreenState();
}
class _NotificationSettingsScreenState extends State<NotificationSettingsScreen>{
 bool _busy=false,_enabled=false;
 String? _message;
 Future<void> _register()async{
  setState(()=>_busy=true);
  try{await DeviceRegistration().registerCurrentDevice();if(mounted)setState(()=>_enabled=true);_message='Is device par notifications register ho gayi hain.';}
  catch(_){_message='Notification permission ya Firebase Messaging setup check karein.';}
  finally{if(mounted)setState(()=>_busy=false);}
 }
 Future<void> _remove()async{
  setState(()=>_busy=true);
  try{await DeviceRegistration().removeCurrentDevice();if(mounted)setState(()=>_enabled=false);_message='Is device ki registration remove ho gayi.';}
  catch(_){_message='Device registration remove nahi ho saki.';}
  finally{if(mounted)setState(()=>_busy=false);}
 }
 @override Widget build(BuildContext context)=>Scaffold(
  appBar:AppBar(title:const Text('Notifications')),
  body:ListView(padding:const EdgeInsets.all(20),children:[
   Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(color:AppTheme.brand.withValues(alpha:.08),borderRadius:BorderRadius.circular(20)),child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(Icons.notifications_active_outlined,color:AppTheme.brand,size:32),SizedBox(height:12),Text('Stay in the loop',style:TextStyle(fontSize:19,fontWeight:FontWeight.w900)),SizedBox(height:6),Text('Register this device to receive message notifications when push delivery is configured.',style:TextStyle(color:AppTheme.muted))])),
   const SizedBox(height:18),
   SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('This device'),subtitle:Text(_enabled?'Device registered':'Device not registered'),value:_enabled,onChanged:_busy?null:(value)=>value?_register():_remove()),
   if(_message!=null)Text(_message!,style:const TextStyle(color:AppTheme.muted)),
   const SizedBox(height:14),
   FilledButton(onPressed:_busy?null:_register,child:Text(_busy?'Please wait…':'Enable notifications')),
   OutlinedButton(onPressed:_busy||!_enabled?null:_remove,child:const Text('Remove this device')),
  ]),
 );
}
