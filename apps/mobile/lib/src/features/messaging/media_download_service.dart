import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class MediaDownloadService {
 MediaDownloadService({required this.apiBaseUrl,http.Client? client,FirebaseAuth? auth})
  :_client=client??http.Client(),_auth=auth??FirebaseAuth.instance;
 final String apiBaseUrl;final http.Client _client;final FirebaseAuth _auth;
 Future<String> getDownloadUrl({required String conversationId,required String messageId})async{
  final user=_auth.currentUser;if(user==null)throw StateError('Sign in required.');
  final token=await user.getIdToken();
  final uri=Uri.parse('${apiBaseUrl.replaceAll(RegExp(r'/$'), '')}/api/media/download')
    .replace(queryParameters:{'conversationId':conversationId,'messageId':messageId});
  final response=await _client.get(uri,headers:{'Authorization':'Bearer $token'});
  if(response.statusCode!=200)throw StateError('Unable to load attachment.');
  final data=jsonDecode(response.body) as Map<String,dynamic>;
  final url=data['downloadUrl'] as String?;
  if(url==null)throw StateError('Download URL missing.');
  return url;
 }
}
