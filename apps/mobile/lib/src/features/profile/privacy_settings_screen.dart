import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'privacy_repository.dart';

class PrivacySettingsScreen extends StatefulWidget {
  const PrivacySettingsScreen({super.key});
  @override State<PrivacySettingsScreen> createState()=>_PrivacySettingsScreenState();
}
class _PrivacySettingsScreenState extends State<PrivacySettingsScreen>{
 final _repository=PrivacyRepository();
 String _lastSeen='everyone',_photo='everyone',_about='everyone';
 bool _readReceipts=true,_online=true,_loaded=false,_saving=false;
 @override Widget build(BuildContext context)=>Scaffold(
  appBar:AppBar(title:const Text('Privacy & Security')),
  body:StreamBuilder(
   stream:_repository.watch(),
   builder:(context,snapshot){
    final data=snapshot.data?.data();
    if(!_loaded&&data!=null){_lastSeen=data['lastSeen'] as String? ??'everyone';_photo=data['photo'] as String? ??'everyone';_about=data['about'] as String? ??'everyone';_readReceipts=data['readReceipts'] as bool? ??true;_online=data['onlineStatus'] as bool? ??true;_loaded=true;}
    return ListView(padding:const EdgeInsets.all(18),children:[
     const Text('Who can see your information',style:TextStyle(fontWeight:FontWeight.w900,fontSize:16)),
     const SizedBox(height:12),
     _audience('Last seen & online',_lastSeen,(v)=>setState(()=>_lastSeen=v)),
     _audience('Profile photo',_photo,(v)=>setState(()=>_photo=v)),
     _audience('About',_about,(v)=>setState(()=>_about=v)),
     const Divider(height:30),
     SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Read receipts'),subtitle:const Text('Share message read status'),value:_readReceipts,onChanged:(v)=>setState(()=>_readReceipts=v)),
     SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Online status'),subtitle:const Text('Show when you are active'),value:_online,onChanged:(v)=>setState(()=>_online=v)),
     const SizedBox(height:18),
     FilledButton(onPressed:_saving?null:()async{
      setState(()=>_saving=true);
      try{await _repository.update(lastSeen:_lastSeen,photo:_photo,about:_about,readReceipts:_readReceipts,onlineStatus:_online);if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Privacy settings saved.')));}
      catch(_){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Settings save nahi ho sakin.')));}
      finally{if(mounted)setState(()=>_saving=false);}
     },child:Text(_saving?'Saving…':'Save settings')),
    ]);
   }),
 );
 Widget _audience(String title,String value,ValueChanged<String> onChanged)=>ListTile(
  contentPadding:EdgeInsets.zero,title:Text(title),
  trailing:DropdownButton<String>(value:value,items:const[
   DropdownMenuItem(value:'everyone',child:Text('Everyone')),
   DropdownMenuItem(value:'contacts',child:Text('Contacts')),
   DropdownMenuItem(value:'nobody',child:Text('Nobody')),
  ],onChanged:(v){if(v!=null)onChanged(v);}),
 );
}
