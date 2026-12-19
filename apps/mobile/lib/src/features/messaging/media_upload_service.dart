import 'dart:convert';
import 'dart:typed_data';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class UploadedMedia {
  final String key;
  final String? publicUrl;
  const UploadedMedia({required this.key, required this.publicUrl});
}

class MediaUploadService {
  MediaUploadService({required this.apiBaseUrl, http.Client? client, FirebaseAuth? auth})
      : _client = client ?? http.Client(), _auth = auth ?? FirebaseAuth.instance;
  final String apiBaseUrl;
  final http.Client _client;
  final FirebaseAuth _auth;

  Future<UploadedMedia> uploadBytes({
    required Uint8List bytes,
    required String fileName,
    required String contentType,
  }) async {
    if (bytes.isEmpty || bytes.length > 100 * 1024 * 1024) {
      throw ArgumentError('File size must be between 1 byte and 100 MB.');
    }
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in required.');
    final token = await user.getIdToken();
    final response = await _client.post(
      Uri.parse('${apiBaseUrl.replaceAll(RegExp(r'/$'), '')}/api/media/presign'),
      headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
      body: jsonEncode({'fileName': fileName, 'contentType': contentType, 'size': bytes.length}),
    );
    if (response.statusCode != 200) throw StateError('Unable to prepare media upload.');
    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    final uploadUrl = payload['uploadUrl'] as String?;
    final key = payload['key'] as String?;
    if (uploadUrl == null || key == null) throw StateError('Upload service returned an invalid response.');
    final upload = await _client.put(Uri.parse(uploadUrl),
      headers: {'Content-Type': contentType}, body: bytes);
    if (upload.statusCode < 200 || upload.statusCode >= 300) {
      throw StateError('Media upload failed with status ${upload.statusCode}.');
    }
    return UploadedMedia(key: key, publicUrl: payload['publicUrl'] as String?);
  }
}
