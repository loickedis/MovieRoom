import 'dart:convert';
import 'dart:io';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

import '../config.dart';

class YoutubeService {
  static const String _uploadScope =
      'https://www.googleapis.com/auth/youtube.upload';

  static bool _initialized = false;

  static Future<YoutubeService> create() async {
    if (!_initialized) {
      await GoogleSignIn.instance.initialize(
        serverClientId: AppConfig.googleWebClientId.isEmpty
            ? null
            : AppConfig.googleWebClientId,
      );
      _initialized = true;
    }
    return YoutubeService._();
  }

  YoutubeService._();

  Future<String> signInAndGetToken() async {
    final account = await GoogleSignIn.instance.authenticate(
      scopeHint: const [_uploadScope],
    );
    final authorization = await account.authorizationClient.authorizeScopes(
      const [_uploadScope],
    );
    return authorization.accessToken;
  }

  Future<void> signOut() => GoogleSignIn.instance.signOut();

  Future<String> uploadVideo(String filePath, String token) async {
    final file = File(filePath);
    final metadata = {
      'snippet': {
        'title': file.uri.pathSegments.last,
        'description': 'MovieRoom',
      },
      'status': {'visibility': 'unlisted'},
    };

    final initRequest = http.Request(
      'POST',
      Uri.parse(
        'https://www.googleapis.com/upload/youtube/v3/videos'
        '?uploadType=resumable&part=snippet,status',
      ),
    )
      ..headers['Authorization'] = 'Bearer $token'
      ..headers['Content-Type'] = 'application/json'
      ..body = jsonEncode(metadata);

    final initResponse = await initRequest.send();
    final location = initResponse.headers['location'];
    if (location == null) {
      final error = await initResponse.stream.bytesToString();
      throw Exception('Upload YouTube impossible : $error');
    }
    await initResponse.stream.drain();

    final uploadRequest = http.StreamedRequest('PUT', Uri.parse(location))
      ..headers['Authorization'] = 'Bearer $token'
      ..headers['Content-Type'] = 'application/octet-stream'
      ..contentLength = await file.length();

    final responseFuture = uploadRequest.send();
    await for (final chunk in file.openRead()) {
      uploadRequest.sink.add(chunk);
    }
    await uploadRequest.sink.close();

    final response = await responseFuture;
    final body = await response.stream.bytesToString();
    if (response.statusCode >= 300) {
      throw Exception('Échec upload YouTube (${response.statusCode}) : $body');
    }

    final json = jsonDecode(body) as Map<String, dynamic>;
    final videoId = json['id'] as String?;
    if (videoId == null) {
      throw Exception('Réponse YouTube invalide');
    }
    return 'https://www.youtube.com/watch?v=$videoId';
  }
}
