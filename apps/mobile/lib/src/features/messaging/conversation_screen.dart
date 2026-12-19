import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class ConversationScreen extends StatefulWidget {
  final String name, initials;
  final Color color;
  const ConversationScreen({super.key, required this.name, required this.initials, required this.color});
  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final List<_LocalMessage> _messages = [
    _LocalMessage('Hey! How are you? 😊', false, '2:12 PM'),
    _LocalMessage('I’m great! 😍\nWhat about you?', true, '2:13 PM'),
    _LocalMessage('Doing well, thanks! ✨', false, '2:14 PM'),
  ];

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send() {
    final value = _controller.text.trim();
    if (value.isEmpty) return;
    setState(() { _messages.add(_LocalMessage(value, true, TimeOfDay.now().format(context))); });
    _controller.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => Navigator.pop(context)),
      titleSpacing: 0,
      title: Row(children: [
        Container(width: 38, height: 38, alignment: Alignment.center, decoration: BoxDecoration(color: widget.color.withValues(alpha: .15), borderRadius: BorderRadius.circular(13)),
          child: Text(widget.initials, style: TextStyle(color: widget.color, fontWeight: FontWeight.w900, fontSize: 12))),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900)),
          const Text('Online', style: TextStyle(color: Color(0xFF20B77A), fontSize: 10)),
        ])),
      ]),
      actions: [
        IconButton(onPressed: () {}, icon: const Icon(Icons.videocam_outlined)),
        IconButton(onPressed: () {}, icon: const Icon(Icons.call_outlined)),
      ],
    ),
    body: Column(children: [
      Expanded(child: ListView.builder(controller: _scroll, padding: const EdgeInsets.fromLTRB(16, 18, 16, 22),
        itemCount: _messages.length + 1, itemBuilder: (context, index) {
          if (index == 0) return const Center(child: Padding(padding: EdgeInsets.only(bottom: 18), child: Text('TODAY', style: TextStyle(color: AppTheme.muted, fontSize: 10, fontWeight: FontWeight.w800))));
          final message = _messages[index - 1];
          return Align(alignment: message.mine ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 290),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.fromLTRB(14, 11, 12, 8),
              decoration: BoxDecoration(
                color: message.mine ? AppTheme.brand : Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18), topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(message.mine ? 18 : 5), bottomRight: Radius.circular(message.mine ? 5 : 18)),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Align(alignment: Alignment.centerLeft, child: Text(message.text, style: TextStyle(color: message.mine ? Colors.white : Theme.of(context).colorScheme.onSurface, fontSize: 13, height: 1.35))),
                const SizedBox(height: 5),
                Text(message.time, style: TextStyle(color: message.mine ? Colors.white70 : AppTheme.muted, fontSize: 9)),
              ]),
            ),
          );
        })),
      SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 12), child: Row(children: [
        IconButton(onPressed: () {}, icon: const Icon(Icons.add_circle_outline_rounded, color: AppTheme.brand)),
        Expanded(child: TextField(controller: _controller, minLines: 1, maxLines: 4,
          textInputAction: TextInputAction.send, onSubmitted: (_) => _send(),
          decoration: const InputDecoration(hintText: 'Type a message...', contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12)))),
        const SizedBox(width: 8),
        Container decoration: const BoxDecoration(color: AppTheme.brand, shape: BoxShape.circle),
          child: IconButton(onPressed: _send, icon: const Icon(Icons.send_rounded, color: Colors.white, size: 19)),
      ]))),
    ]),
  );
}

class _LocalMessage {
  final String text, time;
  final bool mine;
  const _LocalMessage(this.text, this.mine, this.time);
}
