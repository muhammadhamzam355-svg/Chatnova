import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override State<SettingsScreen> createState()=>_SettingsScreenState();
}
class _SettingsScreenState extends State<SettingsScreen>{
  bool _notifications=true,_sound=true,_vibration=true,_autoDownloadWifi=true,_autoDownloadMobile=false,_dataSaver=false,_busy=true;
  String _language='English';
  @override void initState(){super.initState();_load();}
  Future<void> _load()async{
    final p=await SharedPreferences.getInstance();
    if(!mounted)return;
    setState((){
      _notifications=p.getBool('setting_notifications')??true;
      _sound=p.getBool('setting_sound')??true;
      _vibration=p.getBool('setting_vibration')??true;
      _autoDownloadWifi=p.getBool('setting_auto_wifi')??true;
      _autoDownloadMobile=p.getBool('setting_auto_mobile')??false;
      _dataSaver=p.getBool('setting_data_saver')??false;
      _language=p.getString('setting_language')??'English';
      final dark=p.getBool('setting_dark_mode');
      if(dark!=null)AppTheme.mode.value=dark?ThemeMode.dark:ThemeMode.light;
      _busy=false;
    });
  }
  Future<void> _save(String key,bool value)async{final p=await SharedPreferences.getInstance();await p.setBool(key,value);}
  Widget _heading(String text)=>Padding(padding:const EdgeInsets.fromLTRB(4,22,4,8),child:Text(text.toUpperCase(),style:const TextStyle(color:AppTheme.brand,fontSize:11,fontWeight:FontWeight.w900,letterSpacing:1)));
  Widget _switch(String title,String subtitle,bool value,ValueChanged<bool> changed)=>SwitchListTile(
    contentPadding:const EdgeInsets.symmetric(horizontal:4),title:Text(title,style:const TextStyle(fontWeight:FontWeight.w700,fontSize:14)),
    subtitle:Text(subtitle,style:const TextStyle(color:AppTheme.muted,fontSize:11)),value:value,onChanged:_busy?null:changed);
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('Settings')),
    body:_busy?const Center(child:CircularProgressIndicator()):ListView(padding:const EdgeInsets.fromLTRB(18,4,18,30),children:[
      _heading('Appearance'),
      Card(child:Column(children:[
        ListTile(leading:const Icon(Icons.palette_outlined,color:AppTheme.brand),title:const Text('Theme',style:TextStyle(fontWeight:FontWeight.w700)),subtitle:const Text('Choose light or dark appearance'),trailing:DropdownButton<ThemeMode>(
          value:AppTheme.mode.value==ThemeMode.dark?ThemeMode.dark:ThemeMode.light,
          items:const [DropdownMenuItem(value:ThemeMode.light,child:Text('Light')),DropdownMenuItem(value:ThemeMode.dark,child:Text('Dark'))],
          onChanged:(v)async{if(v==null)return;AppTheme.mode.value=v;final p=await SharedPreferences.getInstance();await p.setBool('setting_dark_mode',v==ThemeMode.dark);setState((){});}
        )),
        ListTile(leading:const Icon(Icons.language_rounded,color:AppTheme.brand),title:const Text('Language',style:TextStyle(fontWeight:FontWeight.w700)),subtitle:const Text('App display language'),trailing:DropdownButton<String>(value:_language,items:const [DropdownMenuItem(value:'English',child:Text('English')),DropdownMenuItem(value:'Urdu',child:Text('Urdu'))],onChanged:(v)async{if(v==null)return;setState(()=>_language=v);final p=await SharedPreferences.getInstance();await p.setString('setting_language',v);})),
      ])),
      _heading('Notifications'),
      Card(child:Column(children:[
        _switch('Notifications','Allow ChatNova notifications',_notifications,(v){setState(()=>_notifications=v);_save('setting_notifications',v);}),
        _switch('Sound','Play notification sounds',_sound,(v){setState(()=>_sound=v);_save('setting_sound',v);}),
        _switch('Vibration','Vibrate for new notifications',_vibration,(v){setState(()=>_vibration=v);_save('setting_vibration',v);}),
      ])),
      _heading('Storage & data'),
      Card(child:Column(children:[
        _switch('Auto-download on Wi-Fi','Automatically download shared media on Wi-Fi',_autoDownloadWifi,(v){setState(()=>_autoDownloadWifi=v);_save('setting_auto_wifi',v);}),
        _switch('Auto-download on mobile data','Use mobile data for automatic downloads',_autoDownloadMobile,(v){setState(()=>_autoDownloadMobile=v);_save('setting_auto_mobile',v);}),
        _switch('Data saver','Prefer reduced media data usage',_dataSaver,(v){setState(()=>_dataSaver=v);_save('setting_data_saver',v);}),
      ])),
      _heading('About'),
      Card(child:Column(children:[
        const ListTile(leading:Icon(Icons.info_outline_rounded,color:AppTheme.brand),title:Text('ChatNova'),subtitle:Text('Connect • Chat • Share • Belong'),trailing:Text('v1.0.0')),
        const Divider(height:1),
        const ListTile(leading:Icon(Icons.shield_outlined,color:AppTheme.brand),title:Text('Privacy & security'),subtitle:Text('Manage who can see your information')),
      ])),
      const SizedBox(height:18),
      const Center(child:Text('Made to keep your people closer.',style:TextStyle(color:AppTheme.muted,fontSize:11))),
    ]),
  );
}
