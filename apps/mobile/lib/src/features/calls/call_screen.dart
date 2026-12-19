import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import '../../theme/app_theme.dart';
import 'call_session_controller.dart';
import 'call_signaling_repository.dart';
import 'webrtc_call_client.dart';

class CallScreen extends StatefulWidget {
  final String? recipientUid,callId;
  final String recipientName;
  final Map<String,dynamic>? offer;
  final bool video;
  const CallScreen({super.key,this.recipientUid,this.callId,this.offer,required this.recipientName,this.video=false});
  @override State<CallScreen> createState()=>_CallScreenState();
}
class _CallScreenState extends State<CallScreen>{
 late final WebRtcCallClient _client;
 late final CallSessionController _session;
 bool _muted=false,_camera=true,_ready=false;
 String? _error;
 @override void initState(){super.initState();_client=WebRtcCallClient();_session=CallSessionController(signaling:CallSignalingRepository(),client:_client);_begin();}
 Future<void> _begin()async{
  try{if(widget.callId!=null&&widget.offer!=null){await _session.accept(id:widget.callId!,offer:widget.offer!,video:widget.video);}else if(widget.recipientUid!=null){await _session.start(recipientUid:widget.recipientUid!,video:widget.video);}else{throw StateError('Call target missing');}if(mounted)setState(()=>_ready=true);}
  catch(_){if(mounted)setState(()=>_error='Call start nahi ho saki. Permissions aur network check karein.');}
 }
 @override void dispose(){_session.dispose();super.dispose();}
 @override Widget build(BuildContext context)=>Scaffold(
  backgroundColor:const Color(0xFF11121C),
  appBar:AppBar(backgroundColor:Colors.transparent,foregroundColor:Colors.white,title:Text(widget.video?'Video call':'Voice call')),
  body:SafeArea(child:Column(children:[
   Expanded(child:Stack(fit:StackFit.expand,children:[
    if(widget.video&&_client.remoteRenderer.srcObject!=null)RTCVideoView(_client.remoteRenderer,objectFit:RTCVideoViewObjectFit.RTCVideoViewObjectFitCover)
    else Center(child:Column(mainAxisSize:MainAxisSize.min,children:[
     Container(width:118,height:118,decoration:BoxDecoration(shape:BoxShape.circle,gradient:const LinearGradient(colors:[Color(0xFF2588F4),Color(0xFF6545E8)]),boxShadow:[BoxShadow(color:AppTheme.brand.withValues(alpha:.3),blurRadius:35)]),child:Center(child:Text(widget.recipientName.isEmpty?'C':widget.recipientName.substring(0,1).toUpperCase(),style:const TextStyle(color:Colors.white,fontSize:42,fontWeight:FontWeight.w900)))),
     const SizedBox(height:24),Text(widget.recipientName,style:const TextStyle(color:Colors.white,fontSize:23,fontWeight:FontWeight.w800)),
     const SizedBox(height:8),Text(_error??(_ready?'Calling…':'Connecting…'),style:const TextStyle(color:Colors.white70)),
    ])),
    if(widget.video)Positioned(right:16,top:16,width:112,height:156,child:ClipRRect(borderRadius:BorderRadius.circular(16),child:RTCVideoView(_client.localRenderer,mirror:true,objectFit:RTCVideoViewObjectFit.RTCVideoViewObjectFitCover))),
   ])),
   Padding(padding:const EdgeInsets.fromLTRB(22,18,22,30),child:Row(mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:[
    _control(_muted?Icons.mic_off:Icons.mic,_muted? 'Unmute':'Mute',()async{_muted=!_muted;await _client.setMicrophoneMuted(_muted);if(mounted)setState((){});}),
    if(widget.video)_control(_camera?Icons.videocam:Icons.videocam_off,_camera?'Camera off':'Camera on',()async{_camera=!_camera;await _client.setCameraEnabled(_camera);if(mounted)setState((){});}),
    _control(Icons.call_end,'End',()async{await _session.hangUp();if(mounted)Navigator.pop(context);},danger:true),
   ])),
  ])),
 );
 Widget _control(IconData icon,String label,VoidCallback onTap,{bool danger=false})=>Column(mainAxisSize:MainAxisSize.min,children:[
  IconButton(onPressed:onTap,style:IconButton.styleFrom(backgroundColor:danger?Colors.red:Colors.white.withValues(alpha:.14),foregroundColor:Colors.white,fixedSize:const Size(58,58)),icon:Icon(icon)),
  const SizedBox(height:6),Text(label,style:const TextStyle(color:Colors.white70,fontSize:11))
 ]);
}
