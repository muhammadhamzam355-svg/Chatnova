import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class PushNotificationService {
 PushNotificationService({required this.apiBaseUrl,http.Client? client,FirebaseAuth? auth})
  :_client=client??http.Client(),_auth=auth??FirebaseAuth.instance;
 final String apiBaseUrl;final http.Client _client;final FirebaseAuth _auth;
 Future<void> notifyMessage({required String conversationId,required String messageId})async{
  if(apiBaseUrl.trim().isEmpty)return;
  final user=_auth.currentUser;if(user==null)return;
  final token=await user.getIdToken();
  await _client.post(Uri.parse('${apiBaseUrl.replaceAll(RegExp(r'/$'), '')}/api/notifications/message'),
   headers:{'Authorization':'Bearer $token','Content-Type':'application/json'},
   body:jsonEncode({'conversationId':conversationId,'messageId':messageId}));
 }
 Future<void> notifyCall({required String callId}) async {
  if(apiBaseUrl.trim().isEmpty)return;
  final user=_auth.currentUser;if(user==null)return;
  final token=await user.getIdToken();
  await _client.post(Uri.parse('${apiBaseUrl.replaceAll(RegExp(r'/, '')}/api/notifications/call'),
   headers:{'Authorization':'Bearer $token','Content-Type':'application/json'},body:jsonEncode({'callId':callId}));
 }
}
), '')}/api/notifications/call'),
   headers:{'Authorization':'Bearer $token','Content-Type':'application/json'},body:jsonEncode({'callId':callId}));
 }
}
