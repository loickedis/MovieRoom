import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../models/online_room.dart';

class ApiService {
  ApiService({required this.baseUrl});

  final String baseUrl;

  Future<OnlineRoom> createRoom(String pseudo) =>
      _sendRoom('/rooms', {'pseudo': pseudo});

  Future<OnlineRoom> joinRoom(String id, String code, String pseudo) =>
      _sendRoom('/rooms/$id/join', {'code': code, 'pseudo': pseudo});

  Future<String> uploadMedia(
    String roomId,
    String secretCode,
    String filePath,
  ) async {
    final boundary = 'movie-room-boundary';
    final file = File(filePath);
    final body = BytesBuilder()
      ..add(
        utf8.encode(
          '--$boundary\r\nContent-Disposition: form-data; name="code"\r\n\r\n$secretCode\r\n',
        ),
      )
      ..add(
        utf8.encode(
          '--$boundary\r\nContent-Disposition: form-data; name="file"; filename="${file.uri.pathSegments.last}"\r\nContent-Type: application/octet-stream\r\n\r\n',
        ),
      )
      ..add(await file.readAsBytes())
      ..add(utf8.encode('\r\n--$boundary--\r\n'));

    final responseBody = await _request(
      'POST',
      '/rooms/$roomId/media',
      body: body.toBytes(),
      contentType: 'multipart/form-data; boundary=$boundary',
    );
    final json = jsonDecode(utf8.decode(responseBody)) as Map<String, Object?>;
    return json['manifest_url'] as String;
  }

  Future<OnlineRoom> _sendRoom(
    String path,
    Map<String, Object?> body,
  ) async {
    final responseBody = await _request(
      'POST',
      path,
      body: utf8.encode(jsonEncode(body)),
      contentType: 'application/json',
    );
    return OnlineRoom.fromJson(
      jsonDecode(utf8.decode(responseBody)) as Map<String, Object?>,
    );
  }

  Future<List<int>> _request(
    String method,
    String path, {
    List<int>? body,
    String? contentType,
  }) async {
    final client = HttpClient();
    final request = await client.openUrl(method, Uri.parse('$baseUrl$path'));
    if (contentType != null) {
      request.headers.contentType = ContentType.parse(contentType);
    }
    if (body != null) {
      request.add(body);
    }
    final response = await request.close();
    final responseBody = await response.fold<List<int>>(<int>[], (
      bytes,
      chunk,
    ) => bytes..addAll(chunk));
    if (response.statusCode >= 400) {
      throw HttpException(
        'Erreur API ${response.statusCode} : ${utf8.decode(responseBody)}',
      );
    }
    return responseBody;
  }
}
