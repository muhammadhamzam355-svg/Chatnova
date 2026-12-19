import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class PushNotificationService {
  PushNotificationService({required this.apiBaseUrl, http.Client? client, FirebaseAuth? auth})
      : _client = client ?? http.Client(),
        _auth = auth ?? FirebaseAuth.instance;

  final String apiBaseUrl;
  final http.Client _client;
  final FirebaseAuth _auth;

  Uri _endpoint(String path) {
    final base = apiBaseUrl.replaceAll(RegExp(r'/$'), '');
    return Uri.parse('$base$path');
  }

  Future<void> notifyMessage({required String conversationId, required String messageId}) async {
    if (apiBaseUrl.trim().isEmpty) return;
    final user = _auth.currentUser;
    if (user == null) return;
    final token = await user.getIdToken();
    await _client.post(
      _endpoint('/api/notifications/message'),
      headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
      body: jsonEncode({'conversationId': conversationId, 'messageId': messageId}),
    );
  }

  Future<void> notifyCall({required String callId}) async {
    if (apiBaseUrl.trim().isEmpty) return;
    final user = _auth.currentUser;
    if (user == null) return;
    final token = await user.getIdToken();
    await _client.post(
      _endpoint('/api/notifications/call'),
      headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
      body: jsonEncode({'callId': callId}),
    );
  }
}
