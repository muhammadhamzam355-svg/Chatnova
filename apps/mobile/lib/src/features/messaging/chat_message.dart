import 'package:cloud_firestore/cloud_firestore.dart';
enum MessageKind { text,image,video,audio,document,location,contact,system }
class ChatMessage {
 final String id,conversationId,senderId,text; final MessageKind kind; final DateTime createdAt;
 final List<String> deliveredTo,readBy; final String? replyToId,mediaUrl; final bool edited,deleted;
 const ChatMessage({required this.id,required this.conversationId,required this.senderId,required this.text,required this.kind,required this.createdAt,this.deliveredTo=const[],this.readBy=const[],this.replyToId,this.mediaUrl,this.edited=false,this.deleted=false});
 factory ChatMessage.fromDocument(DocumentSnapshot<Map<String,dynamic>> doc){
  final d=doc.data()??const <String,dynamic>{},raw=d['kind'] as String???'text';
  return ChatMessage(id:doc.id,conversationId:d['conversationId'] as String? ??'',senderId:d['senderId'] as String? ??'',text:d['text'] as String? ??'',kind:MessageKind.values.firstWhere((v)=>v.name==raw,orElse:()=>MessageKind.text),createdAt:(d['createdAt'] as Timestamp?)?.toDate()??DateTime.fromMillisecondsSinceEpoch(0),deliveredTo:List<String>.from(d['deliveredTo']??const[]),readBy:List<String>.from(d['readBy']??const[]),replyToId:d['replyToId'] as String?,mediaUrl:d['mediaUrl'] as String?,edited:d['edited'] as bool? ??false,deleted:d['deleted'] as bool? ??false);
 }
}
