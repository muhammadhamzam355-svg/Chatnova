import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:typed_data';
import '../../theme/app_theme.dart';
import 'chat_message.dart';
import 'chat_repository.dart';
import 'media_upload_service.dart';
import 'chat_actions.dart';
import 'media_download_service.dart';
import '../calls/call_screen.dart';
import '../social/social_repository.dart';

class ConversationScreen extends StatefulWidget {
  final String name, initials;
  final Color color;
  final String? conversationId, peerUid;
  const ConversationScreen({super.key, required this.name, required this.initials, required this.color, this.conversationId, this.peerUid});
  @override State<ConversationScreen> createState() => _ConversationScreenState();
}
class _ConversationScreenState extends State<ConversationScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final _repository = ChatRepository();
  final List<_LocalMessage> _preview = [
    _LocalMessage('Hey! How are you? 😊', false, '2:12 PM'),
    _LocalMessage('I’m great! 😍\nWhat about you?', true, '2:13 PM'),
    _LocalMessage('Doing well, thanks! ✨', false, '2:14 PM'),
  ];
  bool _sending = false;
  bool _readReceiptsEnabled = true;
  bool _uploading = false;
  String? _error;
  @override void initState() { super.initState(); _loadPrivacy(); }
  Future<void> _loadPrivacy() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final snapshot = await FirebaseFirestore.instance.collection('users').doc(uid).collection('settings').doc('privacy').get();
      if (mounted) setState(() => _readReceiptsEnabled = snapshot.data()?['readReceipts'] as bool? ?? true);
    } catch (_) {}
  }
  @override void dispose() { _controller.dispose(); _scroll.dispose(); super.dispose(); }

  Future<void> _send() async {
    final value = _controller.text.trim();
    if (value.isEmpty || _sending) return;
    if (widget.conversationId == null) {
      setState(() { _preview.add(_LocalMessage(value, true, TimeOfDay.now().format(context))); });
      _controller.clear();
      _jumpToBottom();
      return;
    }
    setState(() { _sending = true; _error = null; });
    try {
      await _repository.sendText(conversationId: widget.conversationId!, text: value);
      _controller.clear();
      _jumpToBottom();
    } catch (_) {
      if (mounted) setState(() => _error = 'Message send nahi ho saka. Dobara try karein.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }
  void _jumpToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    });
  }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => Navigator.pop(context)),
      titleSpacing: 0,
      title: Row(children: [
        Container(width: 38, height: 38, alignment: Alignment.center,
          decoration: BoxDecoration(color: widget.color.withValues(alpha: .15), borderRadius: BorderRadius.circular(13)),
          child: Text(widget.initials, style: TextStyle(color: widget.color, fontWeight: FontWeight.w900, fontSize: 12))),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900)),
          const Text('ChatNova conversation', style: TextStyle(color: AppTheme.muted, fontSize: 10)),
        ])),
      ]),
      actions: [
        IconButton(onPressed: widget.peerUid == null ? null : () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CallScreen(recipientUid: widget.peerUid!, recipientName: widget.name, video: true))), icon: const Icon(Icons.videocam_outlined)),
        IconButton(onPressed: widget.peerUid == null ? null : () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CallScreen(recipientUid: widget.peerUid!, recipientName: widget.name))), icon: const Icon(Icons.call_outlined)),
        if (widget.conversationId != null) PopupMenuButton<String>(
          onSelected: (value) async {
            try {
              if (value == 'block') {
                await SocialRepository().blockUser(widget.peerUid!);
                if (context.mounted) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Contact blocked.'))); Navigator.pop(context); }
              } else if (value == 'disappear') {
                final seconds = await showModalBottomSheet<int>(context: context, builder: (sheet) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  ListTile(title: const Text('Off'), onTap: () => Navigator.pop(sheet, 0)),
                  ListTile(title: const Text('24 hours'), onTap: () => Navigator.pop(sheet, 86400)),
                  ListTile(title: const Text('7 days'), onTap: () => Navigator.pop(sheet, 604800)),
                ])));
                if (seconds != null) await ChatActions().setDisappearingMessages(widget.conversationId!, seconds == 0 ? null : Duration(seconds: seconds));
              } else if (value == 'report' && widget.peerUid != null) {
                final reason = await showDialog<String>(context: context, builder: (dialog) {
                  String selected = 'Spam';
                  return StatefulBuilder(builder: (dialog, setDialog) => AlertDialog(
                    title: const Text('Report contact'),
                    content: DropdownButton<String>(value: selected, isExpanded: true,
                      items: const ['Spam','Harassment','Impersonation','Inappropriate content','Other'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),
                      onChanged:(v){if(v!=null)setDialog(()=>selected=v);}),
                    actions:[TextButton(onPressed:()=>Navigator.pop(dialog),child:const Text('Cancel')),
                      FilledButton(onPressed:()=>Navigator.pop(dialog,selected),child:const Text('Submit report'))],
                  ));
                });
                if (reason != null) { await SocialRepository().reportUser(targetUid: widget.peerUid!, reason: reason); if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Report submitted.'))); }
              }
            } catch (_) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Action could not be completed.'))); }
          },
          itemBuilder: (_) => [
            if (widget.peerUid != null) const PopupMenuItem(value: 'report', child: Text('Report contact')),
            if (widget.peerUid != null) const PopupMenuItem(value: 'block', child: Text('Block contact')),
            const PopupMenuItem(value: 'disappear', child: Text('Disappearing messages')),
          ],
        ),
      ],
    ),
    body: Column(children: [
      Expanded(child: widget.conversationId == null
        ? _buildPreview()
        : StreamBuilder<List<ChatMessage>>(
            stream: _repository.watchMessages(widget.conversationId!),
            builder: (context, snapshot) {
              if (snapshot.hasError) return const Center(child: Text('Messages load nahi ho sake.'));
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              final messages = snapshot.data!;
              final currentUid = FirebaseAuth.instance.currentUser?.uid;
              for (final message in messages) {
                if (_readReceiptsEnabled && message.senderId != currentUid && !message.readBy.contains(currentUid)) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    _repository.markRead(widget.conversationId!, message.id).catchError((_) {});
                  });
                }
              }
              if (messages.isEmpty) return const Center(child: Text('Salam! Conversation yahan se shuru karein.'));
              final uid = FirebaseAuth.instance.currentUser?.uid;
              return ListView.builder(controller: _scroll, padding: const EdgeInsets.fromLTRB(16, 18, 16, 22),
                itemCount: messages.length + 1, itemBuilder: (context, index) {
                  if (index == 0) return const Center(child: Padding(padding: EdgeInsets.only(bottom: 18),
                    child: Text('MESSAGES', style: TextStyle(color: AppTheme.muted, fontSize: 10, fontWeight: FontWeight.w800))));
                  final message = messages[index - 1];
                  final mine = message.senderId == uid;
                  if (!message.deleted && message.kind != MessageKind.text) {
                    return _mediaBubble(message, mine);
                  }
                  return GestureDetector(
                    onLongPress: () => _showMessageActions(message, mine),
                    child: _bubble(message.deleted ? 'This message was deleted' : message.text, mine,
                      message.createdAt.millisecondsSinceEpoch == 0 ? '' : TimeOfDay.fromDateTime(message.createdAt).format(context),
                      edited: message.edited, deleted: message.deleted),
                  );
                });
            }),
      ),
      if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 11))),
      if (_uploading) const LinearProgressIndicator(minHeight: 2),
      SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 12), child: Row(children: [
        IconButton(onPressed: _showAttachments, icon: const Icon(Icons.add_circle_outline_rounded, color: AppTheme.brand)),
        Expanded(child: TextField(controller: _controller, minLines: 1, maxLines: 4,
          textInputAction: TextInputAction.send, onSubmitted: (_) => _send(),
          decoration: const InputDecoration(hintText: 'Type a message...', contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12)))),
        const SizedBox(width: 8),
        Container(decoration: const BoxDecoration(color: AppTheme.brand, shape: BoxShape.circle),
          child: IconButton(onPressed: _sending ? null : _send,
            icon: _sending ? const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white))
              : const Icon(Icons.send_rounded, color: Colors.white, size: 19))),
      ]))),
    ]),
  );

  Widget _buildPreview() => ListView(controller:_scroll,padding:const EdgeInsets.fromLTRB(16,18,16,22),children:[
    const Center(child:Padding(padding:EdgeInsets.only(bottom:18),child:Text('PREVIEW MODE',style:TextStyle(color:AppTheme.muted,fontSize:10,fontWeight:FontWeight.w800)))),
    ..._preview.map((m)=>_bubble(m.text,m.mine,m.time)),
  ]);
  Future<void> _showMessageActions(ChatMessage message,bool mine) async {
    if(message.deleted)return;
    final action=await showModalBottomSheet<String>(context:context,showDragHandle:true,builder:(sheet)=>SafeArea(child:Column(
      mainAxisSize:MainAxisSize.min,children:[
        ListTile(leading:const Icon(Icons.copy_rounded),title:const Text('Copy text'),onTap:()=>Navigator.pop(sheet,'copy')),
        if(mine)ListTile(leading:const Icon(Icons.edit_outlined),title:const Text('Edit message'),onTap:()=>Navigator.pop(sheet,'edit')),
        if(mine)ListTile(leading:const Icon(Icons.delete_outline_rounded,color:Colors.red),title:const Text('Delete for everyone'),onTap:()=>Navigator.pop(sheet,'delete')),
      ])));
    if(action==null)return;
    try{
      if(action=='copy')await Clipboard.setData(ClipboardData(text:message.text));
      if(action=='edit'){
        final controller=TextEditingController(text:message.text);
        final value=await showDialog<String>(context:context,builder:(dialog)=>AlertDialog(title:const Text('Edit message'),content:TextField(controller:controller,maxLines:4),actions:[
          TextButton(onPressed:()=>Navigator.pop(dialog),child:const Text('Cancel')),
          FilledButton(onPressed:()=>Navigator.pop(dialog,controller.text),child:const Text('Save')),
        ]));
        controller.dispose();
        if(value!=null)await _repository.editText(widget.conversationId!,message.id,value);
      }
      if(action=='delete')await _repository.deleteForEveryone(widget.conversationId!,message.id);
    }catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Message action failed.')));}
  }

  Widget _mediaBubble(ChatMessage message,bool mine) {
    const apiBase=String.fromEnvironment('CHATNOVA_API_BASE_URL');
    final url=message.mediaUrl;
    final future=url!=null?Future<String>.value(url):apiBase.isEmpty?Future<String>.error(StateError('Media API is not configured.')):MediaDownloadService(apiBaseUrl:apiBase).getDownloadUrl(conversationId:message.conversationId,messageId:message.id);
    return Align(alignment:mine?Alignment.centerRight:Alignment.centerLeft,child:Container(
      constraints:const BoxConstraints(maxWidth:270),margin:const EdgeInsets.only(bottom:10),padding:const EdgeInsets.all(10),
      decoration:BoxDecoration(color:mine?AppTheme.brand:Theme.of(context).colorScheme.surface,borderRadius:BorderRadius.circular(16)),
      child:FutureBuilder<String>(future:future,builder:(context,snapshot){
        if(snapshot.hasError)return const Row(mainAxisSize:MainAxisSize.min,children:[Icon(Icons.attach_file),SizedBox(width:8),Text('Attachment unavailable')]);
        if(!snapshot.hasData)return const SizedBox(width:140,height:70,child:Center(child:CircularProgressIndicator(strokeWidth:2)));
        final mediaUrl=snapshot.data!;
        if(message.kind==MessageKind.image)return ClipRRect(borderRadius:BorderRadius.circular(12),child:Image.network(mediaUrl,width:240,height:190,fit:BoxFit.cover,errorBuilder:(_,__,___)=>const Text('Image could not load')));
        return TextButton.icon(onPressed:()=>launchUrl(Uri.parse(mediaUrl),mode:LaunchMode.externalApplication),
          icon:Icon(message.kind==MessageKind.video?Icons.play_circle_outline:message.kind==MessageKind.audio?Icons.audio_file:Icons.insert_drive_file,color:mine?Colors.white:AppTheme.brand),
          label:Flexible(child:Text(message.text.isEmpty?'Open attachment':message.text,overflow:TextOverflow.ellipsis,style:TextStyle(color:mine?Colors.white:AppTheme.brand))));
      }),
    ));
  }

  Widget _bubble(String text,bool mine,String time,{bool edited=false,bool deleted=false}) => Align(
    alignment:mine?Alignment.centerRight:Alignment.centerLeft,
    child:Container(constraints:const BoxConstraints(maxWidth:290),margin:const EdgeInsets.only(bottom:10),
      padding:const EdgeInsets.fromLTRB(14,11,12,8),
      decoration:BoxDecoration(color:mine?AppTheme.brand:Theme.of(context).colorScheme.surface,
        borderRadius:BorderRadius.only(topLeft:const Radius.circular(18),topRight:const Radius.circular(18),
          bottomLeft:Radius.circular(mine?18:5),bottomRight:Radius.circular(mine?5:18))),
      child:Column(crossAxisAlignment:CrossAxisAlignment.end,children:[
        Align(alignment:Alignment.centerLeft,child:Text(text,style:TextStyle(color:mine?Colors.white:Theme.of(context).colorScheme.onSurface,fontSize:13,height:1.35))),
        const SizedBox(height:5),Text('${edited?'Edited · ':''}$time',style:TextStyle(color:mine?Colors.white70:AppTheme.muted,fontSize:9)),
      ])),
  );
  void _showAttachments() {
    showModalBottomSheet<void>(context:context,showDragHandle:true,builder:(sheetContext)=>SafeArea(child:Padding(
      padding:const EdgeInsets.all(20),child:Wrap(spacing:18,runSpacing:18,children:[
        _Attachment(icon:Icons.photo_outlined,label:'Gallery',onTap:()=>_pickImage(ImageSource.gallery)),
        _Attachment(icon:Icons.camera_alt_outlined,label:'Camera',onTap:()=>_pickImage(ImageSource.camera)),
        _Attachment(icon:Icons.insert_drive_file_outlined,label:'Document',onTap:()=>_pickFile(audio:false)),
        _Attachment(icon:Icons.mic_none_rounded,label:'Audio',onTap:()=>_pickFile(audio:true)),
        const _Attachment(icon:Icons.location_on_outlined,label:'Location'),
        const _Attachment(icon:Icons.person_outline_rounded,label:'Contact'),
      ]))));
  }

  Future<void> _pickImage(ImageSource source) async {
    Navigator.pop(context);
    if(widget.conversationId==null){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Live chat open karne ke baad media bhejein.')));return;}
    try{
      final file=await ImagePicker().pickImage(source:source,imageQuality:88,maxWidth:2200);
      if(file==null)return;
      final bytes=await file.readAsBytes();
      final type=file.mimeType??(file.path.toLowerCase().endsWith('.png')?'image/png':'image/jpeg');
      await _uploadAndSend(bytes,file.name,type,'image');
    }catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Image upload nahi ho saki.')));}
  }

  Future<void> _pickFile({required bool audio}) async {
    Navigator.pop(context);
    if(widget.conversationId==null){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Live chat open karne ke baad file bhejein.')));return;}
    try{
      final result=await FilePicker.platform.pickFiles(withData:true,type:audio?FileType.audio:FileType.custom,
        allowedExtensions:audio?null:['pdf','doc','docx','txt','jpg','png','mp4']);
      if(result==null||result.files.isEmpty)return;
      final file=result.files.first,bytes=file.bytes;
      if(bytes==null)throw StateError('File data unavailable.');
      final ext=file.extension?.toLowerCase()??'';
      final kind=audio?'audio':(ext=='mp4'?'video':(ext=='jpg'||ext=='png'?'image':'document'));
      final mime=audio?(ext=='mp3'?'audio/mpeg':'audio/ogg'):(ext=='pdf'?'application/pdf':ext=='mp4'?'video/mp4':ext=='jpg'?'image/jpeg':ext=='png'?'image/png':'application/octet-stream');
      await _uploadAndSend(bytes,file.name,mime,kind);
    }catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('File upload nahi ho saki.')));}
  }

  Future<void> _uploadAndSend(List<int> bytes,String name,String mime,String kind) async {
    if(_uploading)return;
    setState(()=>_uploading=true);
    try{
      const apiBase=String.fromEnvironment('CHATNOVA_API_BASE_URL');
      if(apiBase.isEmpty)throw StateError('API base URL configure nahi hai.');
      final uploaded=await MediaUploadService(apiBaseUrl:apiBase).uploadBytes(bytes:Uint8List.fromList(bytes),fileName:name,contentType:mime);
      await ChatActions().sendMedia(conversationId:widget.conversationId!,kind:kind,storageKey:uploaded.key,publicUrl:uploaded.publicUrl,caption:name);
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Attachment sent.')));
    }catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Upload failed. API URL aur storage setup check karein.')));}
    finally{if(mounted)setState(()=>_uploading=false);}
  }
}
class _Attachment extends StatelessWidget {
 final IconData icon;final String label;final VoidCallback? onTap;
 const _Attachment({required this.icon,required this.label,this.onTap});
 @override Widget build(BuildContext context)=>SizedBox(width:82,child:InkWell(onTap:onTap,child:Column(children:[
  Container(width:54,height:54,decoration:BoxDecoration(color:AppTheme.brand.withValues(alpha:.1),borderRadius:BorderRadius.circular(18)),child:Icon(icon,color:AppTheme.brand)),
  const SizedBox(height:6),Text(label,style:const TextStyle(fontSize:11,fontWeight:FontWeight.w600))
 ]))));
}
class _LocalMessage { final String text,time;final bool mine;const _LocalMessage(this.text,this.mine,this.time); }
