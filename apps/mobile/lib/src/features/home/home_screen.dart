import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../messaging/conversation_screen.dart';
import '../messaging/chat_repository.dart';
import '../messaging/chat_actions.dart';
import '../messaging/people_search_screen.dart';
import '../messaging/create_group_screen.dart';
import '../profile/profile_screen.dart';
import '../profile/privacy_settings_screen.dart';
import '../calls/call_signaling_repository.dart';
import '../calls/call_screen.dart';
import '../social/social_repository.dart';
import '../social/channel_repository.dart';
import '../notifications/notification_settings_screen.dart';

const _people = <_Person>[
  _Person('Ayesha Khan', 'Typing...', '2:14 PM', 'AK', Color(0xFFF1A4B7), 2, true),
  _Person('Friends Group', 'Nice! 😂', '1:50 PM', 'FG', Color(0xFF39B99A), 24, false),
  _Person('Tech Lovers', 'New update is amazing!', '1:32 PM', 'TL', Color(0xFF2877D8), 8, false),
  _Person('Family ❤️', 'Okay beta 💕', '12:45 PM', 'FM', Color(0xFFD98B54), 0, false),
  _Person('Ali Raza', 'Voice note', '12:20 PM', 'AR', Color(0xFF8D7BE8), 0, false),
  _Person('Study Group', 'Great 👍', '11:50 AM', 'SG', Color(0xFF238D70), 3, false),
];

class _Person {
  final String name, message, time, initials;
  final Color color;
  final int unread;
  final bool typing;
  const _Person(this.name, this.message, this.time, this.initials, this.color, this.unread, this.typing);
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  bool _searching = false;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _ChatsPage(query: _search.text),
      const _UpdatesPage(),
      const _CommunitiesPage(),
      const _CallsPage(),
      const _ProfilePage(),
    ];
    return Scaffold(
      appBar: _tab == 4 ? null : AppBar(
        title: _searching
            ? TextField(controller: _search, autofocus: true, onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(hintText: 'Search chats and people', border: InputBorder.none, filled: false))
            : Text(const ['ChatNova', 'Updates', 'Communities', 'Calls', ''][_tab]),
        actions: [
          if (_tab == 0) IconButton(onPressed: () => setState(() => _searching = !_searching),
            icon: Icon(_searching ? Icons.close_rounded : Icons.search_rounded)),
          if (_tab == 0) IconButton(onPressed: () => _showNewChat(context), icon: const Icon(Icons.add_comment_outlined)),
          if (_tab == 1) IconButton(onPressed: () => _createStory(context), icon: const Icon(Icons.camera_alt_outlined)),
          if (_tab == 2) IconButton(onPressed: () => _createCommunity(context), icon: const Icon(Icons.add_rounded)),
          if (_tab == 3) IconButton(onPressed: () {}, icon: const Icon(Icons.tune_rounded)),
        ],
      ),
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (value) => setState(() { _tab = value; _searching = false; _search.clear(); }),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline_rounded), selectedIcon: Icon(Icons.chat_bubble_rounded), label: 'Chats'),
          NavigationDestination(icon: Icon(Icons.refresh_rounded), selectedIcon: Icon(Icons.refresh_rounded), label: 'Updates'),
          NavigationDestination(icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups_rounded), label: 'Communities'),
          NavigationDestination(icon: Icon(Icons.call_outlined), selectedIcon: Icon(Icons.call_rounded), label: 'Calls'),
          NavigationDestination(icon: Icon(Icons.person_outline_rounded), selectedIcon: Icon(Icons.person_rounded), label: 'Profile'),
        ],
      ),
    );
  }

  Future<void> _createStory(BuildContext context) async {
    final controller = TextEditingController();
    final text = await showDialog<String>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Create text update'),
      content: TextField(controller: controller, maxLength: 500, maxLines: 4, decoration: const InputDecoration(hintText: 'What would you like to share?')),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text), child: const Text('Share'))],
    ));
    controller.dispose();
    if (text == null || text.trim().isEmpty) return;
    try { await SocialRepository().publishTextStory(text); }
    catch (_) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Update publish nahi ho saki.'))); }
  }

  Future<void> _createCommunity(BuildContext context) async {
    final name = TextEditingController(), description = TextEditingController();
    final result = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Create community'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: name, maxLength: 60, decoration: const InputDecoration(labelText: 'Community name')),
        TextField(controller: description, maxLength: 500, maxLines: 3, decoration: const InputDecoration(labelText: 'Description')),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Create'))],
    ));
    if (result == true) {
      try { await SocialRepository().createCommunity(name: name.text, description: description.text); }
      catch (_) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Community create nahi ho saki.'))); }
    }
    name.dispose(); description.dispose();
  }

  void _showNewChat(BuildContext context) {
    showModalBottomSheet<void>(context: context, showDragHandle: true, builder: (context) => SafeArea(
      child: Padding(padding: const EdgeInsets.all(22), child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('Start a conversation', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
        const SizedBox(height: 18),
        _ActionTile(icon: Icons.person_add_alt_1_rounded, title: 'Find people', subtitle: 'Search by unique username', onTap: () { Navigator.pop(context); Navigator.of(this.context).push(MaterialPageRoute<void>(builder: (_) => const PeopleSearchScreen())); }),
        _ActionTile(icon: Icons.group_add_rounded, title: 'New group', subtitle: 'Chat with multiple people', onTap: () async {
          Navigator.pop(context);
          final navContext = this.context;
          final id = await Navigator.of(navContext).push<String>(MaterialPageRoute<String>(builder: (_) => const CreateGroupScreen()));
          if (id != null && mounted) {
            final doc = await FirebaseFirestore.instance.collection('conversations').doc(id).get();
            final title = doc.data()?['title'] as String? ?? 'Group chat';
            if (mounted) Navigator.of(navContext).push(MaterialPageRoute<void>(builder: (_) =>
              ConversationScreen(name: title, initials: title.isEmpty ? 'G' : title.substring(0, 1).toUpperCase(), color: AppTheme.brand, conversationId: id)));
          }
        }),
      ])),
    ));
  }
}

class _ChatsPage extends StatelessWidget {
  final String query;
  const _ChatsPage({required this.query});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 22), children: [
    Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF2588F4), Color(0xFF6545E8)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: AppTheme.brand.withValues(alpha: .18), blurRadius: 22, offset: const Offset(0, 10))],
      ),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Your people, one place.', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 5),
          Text('Connect • Chat • Share • Belong', style: TextStyle(color: Colors.white.withValues(alpha: .86), fontSize: 11)),
        ])),
        Container(width: 48, height: 48, decoration: BoxDecoration(color: Colors.white.withValues(alpha: .18), borderRadius: BorderRadius.circular(16)),
          child: const Icon(Icons.forum_rounded, color: Colors.white, size: 27)),
      ]),
    ),
    const SizedBox(height: 22),
    const _SectionHeading('Your conversations', trailing: 'Live'),
    const SizedBox(height: 10),
    StreamBuilder(
      stream: ChatRepository().watchConversations(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Padding(padding: EdgeInsets.all(20), child: Text('Chats load nahi ho sake.'));
        if (!snapshot.hasData) return const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator()));
        final docs = snapshot.data!.docs.where((doc) {
          final data = doc.data();
          return (data['lastMessage'] as String? ?? '').toLowerCase().contains(query.toLowerCase()) ||
            doc.id.toLowerCase().contains(query.toLowerCase());
        }).toList();
        if (docs.isEmpty) return const Padding(padding: EdgeInsets.all(26), child: Center(child: Text('Abhi koi chat nahi. + se kisi ko username ke zariye dhoondein.')));
        return Column(children: docs.map((doc) => _LiveConversationTile(data: doc.data(), id: doc.id)).toList());
      },
    ),
  ]);
}

class _LiveConversationTile extends StatelessWidget {
  final String id;
  final Map<String, dynamic> data;
  const _LiveConversationTile({required this.id, required this.data});
  @override
  Widget build(BuildContext context) {
    final members = List<String>.from(data['memberIds'] ?? const []);
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final other = members.firstWhere((value) => value != uid, orElse: () => '');
    return FutureBuilder(
      future: other.isEmpty ? null : FirebaseFirestore.instance.collection('publicProfiles').doc(other).get(),
      builder: (context, snapshot) {
        final user = snapshot.data?.data() ?? const <String, dynamic>{};
        final name = (data['title'] as String?) ?? (user['displayName'] as String?) ?? (user['username'] as String?) ?? 'ChatNova conversation';
        final initial = name.isEmpty ? 'C' : name.substring(0, 1).toUpperCase();
        final message = data['lastMessage'] as String? ?? 'Start a conversation';
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          leading: CircleAvatar(backgroundColor: AppTheme.brand.withValues(alpha: .12),
            child: Text(initial, style: const TextStyle(color: AppTheme.brand, fontWeight: FontWeight.w800))),
          title: Text(name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
          subtitle: Text(message, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppTheme.muted, fontSize: 11)),
          trailing: PopupMenuButton<String>(
            icon: const Icon(Icons.more_horiz_rounded, color: AppTheme.muted),
            onSelected: (action) async {
              try {
                if (action == 'pin') await ChatActions().setPinned(id, true);
                if (action == 'unpin') await ChatActions().setPinned(id, false);
                if (action == 'archive') await ChatActions().setArchived(id, true);
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(action == 'archive' ? 'Chat archived.' : action == 'pin' ? 'Chat pinned.' : 'Chat unpinned.')));
              } catch (_) {
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Chat action failed.')));
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'pin', child: Text('Pin chat')),
              PopupMenuItem(value: 'unpin', child: Text('Unpin chat')),
              PopupMenuItem(value: 'archive', child: Text('Archive chat')),
            ],
          ),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) =>
            ConversationScreen(name: name, initials: initial, color: AppTheme.brand, conversationId: id, peerUid: data['type'] == 'direct' ? other : null))),
        );
      },
    );
  }
}

class _ChatTile extends StatelessWidget {
  final _Person person;
  const _ChatTile({required this.person});
  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(18),
    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ConversationScreen(name: person.name, initials: person.initials, color: person.color))),
    child: Padding(padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 3), child: Row(children: [
      _Avatar(initials: person.initials, color: person.color, size: 49, online: person.name == 'Ayesha Khan'),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(person.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
        const SizedBox(height: 5),
        Text(person.typing ? 'Typing…' : person.message, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12, color: person.typing ? AppTheme.brand : AppTheme.muted, fontWeight: person.typing ? FontWeight.w700 : FontWeight.w400)),
      ])),
      const SizedBox(width: 8),
      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(person.time, style: const TextStyle(fontSize: 10, color: AppTheme.muted)),
        const SizedBox(height: 7),
        if (person.unread > 0) Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: const BoxDecoration(color: AppTheme.brand, shape: BoxShape.circle),
          child: Text('${person.unread}', style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800))),
      ]),
    ])),
  );
}

class _UpdatesPage extends StatelessWidget {
  const _UpdatesPage();
  @override
  Widget build(BuildContext context) => StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
    stream: SocialRepository().watchRecentStories(),
    builder: (context, snapshot) => ListView(padding: const EdgeInsets.all(18), children: [
      const _SectionHeading('Stories', trailing: '24 hours'),
      const SizedBox(height: 14),
      if (snapshot.hasError) const Text('Updates load nahi ho sakin.'),
      if (!snapshot.hasData && !snapshot.hasError) const Center(child:CircularProgressIndicator()),
      if (snapshot.hasData && snapshot.data!.docs.isEmpty) const Text('Abhi koi updates nahi. Camera icon se apni update share karein.',style:TextStyle(color:AppTheme.muted)),
      ...?snapshot.data?.docs.map((doc) {
        final data=doc.data();
        final owner=data['ownerId'] as String? ?? '';
        return FutureBuilder<DocumentSnapshot<Map<String,dynamic>>>(
          future:FirebaseFirestore.instance.collection('publicProfiles').doc(owner).get(),
          builder:(context,profile){
            final p=profile.data?.data()??const <String,dynamic>{};
            final name=p['displayName'] as String? ?? p['username'] as String? ?? 'ChatNova user';
            return Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Row(children:[const CircleAvatar(child:Icon(Icons.person)),const SizedBox(width:10),Expanded(child:Text(name,style:const TextStyle(fontWeight:FontWeight.w800))),const Text('Story',style:TextStyle(color:AppTheme.brand,fontSize:11))]),
              const SizedBox(height:12),Text(data['text'] as String? ?? 'Shared a moment',style:const TextStyle(fontSize:15)),
            ])));
          });
      }),
    ]),
  );
}

class _CommunitiesPage extends StatelessWidget {
  const _CommunitiesPage();
  @override
  Widget build(BuildContext context) => StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
    stream:SocialRepository().watchCommunities(),
    builder:(context,snapshot)=>ListView(padding:const EdgeInsets.all(18),children:[
      Container(padding:const EdgeInsets.all(22),decoration:BoxDecoration(borderRadius:BorderRadius.circular(24),gradient:const LinearGradient(colors:[Color(0xFFE8F0FF),Color(0xFFF0E9FF)])),
       child:const Column(children:[Icon(Icons.hub_rounded,color:AppTheme.brand,size:40),SizedBox(height:12),Text('Explore Communities',style:TextStyle(fontSize:18,fontWeight:FontWeight.w900,color:AppTheme.ink)),SizedBox(height:5),Text('Create a space for people who share your interests',style:TextStyle(color:Color(0xFF6E7183),fontSize:12))])),
      const SizedBox(height:22),const _SectionHeading('Discover communities'),
      if(snapshot.hasError)const Text('Communities load nahi ho sakin.'),
      if(!snapshot.hasData&&!snapshot.hasError)const Center(child:CircularProgressIndicator()),
      if(snapshot.hasData&&snapshot.data!.docs.isEmpty)const Padding(padding:EdgeInsets.all(20),child:Text('Abhi koi community nahi. + se pehli community banayein.')),
      ...?snapshot.data?.docs.map((doc){
       final d=doc.data();final members=List<String>.from(d['memberIds']??const[]);final uid=FirebaseAuth.instance.currentUser?.uid;final joined=uid!=null&&members.contains(uid);
       return Card(child:ListTile(leading:const CircleAvatar(child:Icon(Icons.groups_rounded)),title:Text(d['name'] as String? ?? 'Community',style:const TextStyle(fontWeight:FontWeight.w800)),subtitle:Text('${members.length} members · ${d['description']??''}',maxLines:2,overflow:TextOverflow.ellipsis),trailing:TextButton(onPressed:joined?null:()async{try{await SocialRepository().joinCommunity(doc.id);}catch(_){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Join nahi ho saka.')));}},child:Text(joined?'Joined':'Join'))));
      }),
      const SizedBox(height:26),
      const _ChannelSection(),
    ]),
  );
}

class _ChannelSection extends StatelessWidget {
  const _ChannelSection();
  @override Widget build(BuildContext context)=>StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(
    stream:ChannelRepository().watchChannels(),
    builder:(context,snapshot)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const _SectionHeading('Channels',trailing:'Discover'),
      if(snapshot.hasError)const Text('Channels load nahi ho sake.'),
      if(!snapshot.hasData&&!snapshot.hasError)const Center(child:CircularProgressIndicator()),
      ...?snapshot.data?.docs.map((doc){
        final d=doc.data(),followers=List<String>.from(d['followerIds']??const[]),uid=FirebaseAuth.instance.currentUser?.uid;
        final followed=uid!=null&&followers.contains(uid);
        return ListTile(leading:const CircleAvatar(child:Icon(Icons.campaign_rounded)),title:Text(d['name'] as String? ?? 'Channel',style:const TextStyle(fontWeight:FontWeight.w800)),subtitle:Text('${followers.length} followers'),trailing:TextButton(onPressed:followed?null:()async{try{await ChannelRepository().follow(doc.id);}catch(_){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Follow nahi ho saka.')));}},child:Text(followed?'Following':'Follow')));
      }),
      Align(alignment:Alignment.centerLeft,child:TextButton.icon(onPressed:()async{
        final name=TextEditingController(),description=TextEditingController();
        final ok=await showDialog<bool>(context:context,builder:(dialog)=>AlertDialog(title:const Text('Create channel'),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:name,decoration:const InputDecoration(labelText:'Channel name')),TextField(controller:description,decoration:const InputDecoration(labelText:'Description'))]),actions:[TextButton(onPressed:()=>Navigator.pop(dialog,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(dialog,true),child:const Text('Create'))]));
        if(ok==true){try{await ChannelRepository().createChannel(name:name.text,description:description.text);}catch(_){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Channel create nahi ho saka.')));}}
        name.dispose();description.dispose();
      },icon:const Icon(Icons.add),label:const Text('Create channel'))),
    ]),
  );
}

class _CallsPage extends StatelessWidget {
  const _CallsPage();
  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: CallSignalingRepository().watchIncoming(),
    builder: (context, incoming) {
      final calls = incoming.data?.docs ?? [];
      return ListView(padding: const EdgeInsets.all(18), children: [
        const _SectionHeading('Incoming calls'),
        const SizedBox(height: 10),
        if (incoming.hasError) const Text('Calls load nahi ho sakin.'),
        if (calls.isEmpty && !incoming.hasError) const Text('No incoming calls right now.', style: TextStyle(color: AppTheme.muted)),
        ...calls.map((doc) {
          final data = doc.data();
          final caller = data['callerId'] as String? ?? '';
          final video = data['kind'] == 'video';
          return ListTile(
            leading: const CircleAvatar(child: Icon(Icons.call_received_rounded)),
            title: Text('Incoming ${video ? 'video' : 'voice'} call'),
            subtitle: Text(caller),
            trailing: FilledButton(onPressed: data['offer'] is Map ? () {
              final offer = data['offer'] as Map;
              Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) =>
                CallScreen(callId: doc.id, offer: Map<String,dynamic>.from(offer), recipientName: caller, video: video)));
            } : null, child: const Text('Answer')),
          );
        }),
        const SizedBox(height: 22),
        const _SectionHeading('Recent calls'),
        const SizedBox(height: 10),
        StreamBuilder(
          stream: CallSignalingRepository().watchRecentCalls(),
          builder: (context, recent) {
            if (recent.hasError) return const Text('Call history load nahi ho saki.');
            if (!recent.hasData) return const Center(child: CircularProgressIndicator());
            final docs = recent.data!.docs;
            if (docs.isEmpty) return const Text('No recent calls.', style: TextStyle(color: AppTheme.muted));
            return Column(children: docs.map((doc) {
              final data = doc.data();
              final uid = FirebaseAuth.instance.currentUser?.uid;
              final other = (data['participants'] as List<dynamic>? ?? []).whereType<String>().firstWhere((id) => id != uid, orElse: () => '');
              final video = data['kind'] == 'video';
              return ListTile(
                leading: CircleAvatar(backgroundColor: AppTheme.brand.withValues(alpha:.12), child: Icon(video?Icons.videocam_outlined:Icons.call_outlined,color:AppTheme.brand)),
                title: Text(other.isEmpty?'ChatNova call':other,style:const TextStyle(fontWeight:FontWeight.w700)),
                subtitle: Text('${data['status'] ?? 'call'} · ${data['kind'] ?? 'voice'}'),
                trailing: Icon(data['callerId']==uid?Icons.call_made:Icons.call_received,color:AppTheme.brand),
              );
            }).toList());
          },
        ),
      ]);
    },
  );
}

class _ProfilePage extends StatelessWidget {
  const _ProfilePage();
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final name = user?.displayName ?? 'ChatNova User';
    return ListView(padding: const EdgeInsets.fromLTRB(18, 24, 18, 24), children: [
      Row(children: [
        const _Avatar(initials: 'CN', color: AppTheme.brand, size: 66),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text(user?.email ?? 'Set up your profile', style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
        ])),
        IconButton(onPressed: () {}, icon: const Icon(Icons.edit_outlined)),
      ]),
      const SizedBox(height: 28),
      const _SectionHeading('Account'),
      const SizedBox(height: 10),
      _ActionTile(icon: Icons.person_outline_rounded, title: 'Profile details', subtitle: 'Name, photo and about', onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ProfileScreen()))),
      _ActionTile(icon: Icons.lock_outline_rounded, title: 'Privacy & Security', subtitle: 'Last seen, blocked contacts, read receipts', onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PrivacySettingsScreen()))),
      _ActionTile(icon: Icons.notifications_none_rounded, title: 'Notifications', subtitle: 'Messages, groups and calls', onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const NotificationSettingsScreen()))),
      _ActionTile(icon: Icons.storage_outlined, title: 'Storage & Data', subtitle: 'Network usage and downloads', onTap: () {}),
      _ActionTile(icon: Icons.palette_outlined, title: 'Appearance', subtitle: 'Light and dark theme', onTap: () {
        AppTheme.mode.value = Theme.of(context).brightness == Brightness.dark ? ThemeMode.light : ThemeMode.dark;
      }),
      _ActionTile(icon: Icons.help_outline_rounded, title: 'Help & Support', subtitle: 'FAQs and contact support', onTap: () {}),
      const SizedBox(height: 8),
      OutlinedButton.icon(onPressed: () async => FirebaseAuth.instance.signOut(),
        icon: const Icon(Icons.logout_rounded), label: const Text('Sign out')),
    ]);
  }
}

class _Avatar extends StatelessWidget {
  final String initials;
  final Color color;
  final double size;
  final bool online;
  const _Avatar({required this.initials, required this.color, this.size = 44, this.online = false});
  @override
  Widget build(BuildContext context) => Stack(clipBehavior: Clip.none, children: [
    Container(width: size, height: size, alignment: Alignment.center,
      decoration: BoxDecoration(color: color.withValues(alpha: .15), borderRadius: BorderRadius.circular(size * .34)),
      child: Text(initials, style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: size * .28))),
    if (online) Positioned(right: -1, bottom: -1, child: Container(width: 13, height: 13,
      decoration: BoxDecoration(color: const Color(0xFF20B77A), shape: BoxShape.circle, border: Border.all(color: Theme.of(context).scaffoldBackgroundColor, width: 2)))),
  ]);
}

class _SectionHeading extends StatelessWidget {
  final String title;
  final String? trailing;
  const _SectionHeading(this.title, {this.trailing});
  @override
  Widget build(BuildContext context) => Row(children: [
    Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: -.3))),
    if (trailing != null) Text(trailing!, style: const TextStyle(color: AppTheme.brand, fontSize: 11, fontWeight: FontWeight.w800)),
  ]);
}

class _StoryAvatar extends StatelessWidget {
  final String name, initials;
  final Color color;
  final bool own;
  const _StoryAvatar({required this.name, required this.initials, required this.color, this.own = false});
  @override
  Widget build(BuildContext context) => SizedBox(width: 76, child: Column(children: [
    Container(padding: const EdgeInsets.all(3), decoration: BoxDecoration(shape: BoxShape.circle,
      border: Border.all(color: own ? Colors.transparent : AppTheme.brand, width: 2.2)),
      child: _Avatar(initials: initials, color: color, size: 53)),
    const SizedBox(height: 7),
    Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
  ]));
}

class _UpdateCard extends StatelessWidget {
  final String name, time, initials, caption;
  final Color color;
  const _UpdateCard({required this.name, required this.time, required this.initials, required this.color, required this.caption});
  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [_Avatar(initials: initials, color: color, size: 39), const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)), Text(time, style: const TextStyle(color: AppTheme.muted, fontSize: 10))])),
      const Icon(Icons.more_horiz_rounded, color: AppTheme.muted),
    ]),
    const SizedBox(height: 16),
    Container(height: 150, width: double.infinity, alignment: Alignment.center,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), gradient: LinearGradient(colors: [color.withValues(alpha: .18), AppTheme.brand.withValues(alpha: .10)])),
      child: Icon(Icons.photo_outlined, size: 46, color: color)),
    const SizedBox(height: 10),
    Text(caption, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
  ])));
}

class _CommunityTile extends StatelessWidget {
  final IconData icon;
  final String name, detail;
  final Color color;
  const _CommunityTile({required this.icon, required this.name, required this.detail, required this.color});
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(children: [
    Container(width: 48, height: 48, decoration: BoxDecoration(color: color.withValues(alpha: .13), borderRadius: BorderRadius.circular(16)), child: Icon(icon, color: color)),
    const SizedBox(width: 12),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)), Text(detail, style: const TextStyle(color: AppTheme.muted, fontSize: 11))])),
    const Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
  ]));
}

class _CallTile extends StatelessWidget {
  final String name, detail, initials;
  final Color color;
  final bool video;
  const _CallTile({required this.name, required this.detail, required this.initials, required this.color, required this.video});
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Row(children: [
    _Avatar(initials: initials, color: color, size: 47),
    const SizedBox(width: 12),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)), Text(detail, style: const TextStyle(color: AppTheme.muted, fontSize: 11))])),
    Icon(video ? Icons.videocam_outlined : Icons.call_outlined, color: AppTheme.brand),
  ]));
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  const _ActionTile({required this.icon, required this.title, required this.subtitle, required this.onTap});
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
    leading: Container(width: 42, height: 42, decoration: BoxDecoration(color: AppTheme.brand.withValues(alpha: .10), borderRadius: BorderRadius.circular(14)), child: Icon(icon, color: AppTheme.brand, size: 21)),
    title: Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
    subtitle: Text(subtitle, style: const TextStyle(fontSize: 10, color: AppTheme.muted)),
    trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
    onTap: onTap,
  );
}
