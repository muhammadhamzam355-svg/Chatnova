import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import 'chat_message.dart';
import 'chat_repository.dart';
import '../calls/call_screen.dart';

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
  String? _error;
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
              if (messages.isEmpty) return const Center(child: Text('Salam! Conversation yahan se shuru karein.'));
              final uid = FirebaseAuth.instance.currentUser?.uid;
              return ListView.builder(controller: _scroll, padding: const EdgeInsets.fromLTRB(16, 18, 16, 22),
                itemCount: messages.length + 1, itemBuilder: (context, index) {
                  if (index == 0) return const Center(child: Padding(padding: EdgeInsets.only(bottom: 18),
                    child: Text('MESSAGES', style: TextStyle(color: AppTheme.muted, fontSize: 10, fontWeight: FontWeight.w800))));
                  final message = messages[index - 1];
                  final mine = message.senderId == uid;
                  return _bubble(message.deleted ? 'This message was deleted' : message.text, mine,
                    message.createdAt.millisecondsSinceEpoch == 0 ? '' : TimeOfDay.fromDateTime(message.createdAt).format(context),
                    edited: message.edited, deleted: message.deleted);
                });
            }),
      ),
      if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 11))),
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
    showModalBottomSheet<void>(context:context,showDragHandle:true,builder:(context)=>SafeArea(child:Padding(
      padding:const EdgeInsets.all(20),child:Wrap(spacing:18,runSpacing:18,children:const [
        _Attachment(icon:Icons.photo_outlined,label:'Gallery'),_Attachment(icon:Icons.camera_alt_outlined,label:'Camera'),
        _Attachment(icon:Icons.insert_drive_file_outlined,label:'Document'),_Attachment(icon:Icons.mic_none_rounded,label:'Audio'),
        _Attachment(icon:Icons.location_on_outlined,label:'Location'),_Attachment(icon:Icons.person_outline_rounded,label:'Contact'),
      ]))));
  }
}
class _Attachment extends StatelessWidget {
 final IconData icon;final String label;
 const _Attachment({required this.icon,required this.label});
 @override Widget build(BuildContext context)=>SizedBox(width:82,child:Column(children:[
  Container(width:54,height:54,decoration:BoxDecoration(color:AppTheme.brand.withValues(alpha:.1),borderRadius:BorderRadius.circular(18)),child:Icon(icon,color:AppTheme.brand)),
  const SizedBox(height:6),Text(label,style:const TextStyle(fontSize:11,fontWeight:FontWeight.w600))
 ]));
}
class _LocalMessage { final String text,time;final bool mine;const _LocalMessage(this.text,this.mine,this.time); }
