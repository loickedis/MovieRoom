import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:movie_room/services/local_video_server.dart';

void main() {
  late Directory tempDir;
  late File file;
  late LocalVideoServer server;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('movie_room_test');
    file = File('${tempDir.path}/video.mp4');
    await file.writeAsBytes(List<int>.generate(1024, (i) => i % 251));
    server = await LocalVideoServer.start(file);
  });

  tearDownAll(() async {
    await server.close();
    await tempDir.delete(recursive: true);
  });

  Future<HttpClientResponse> get({String? range}) async {
    final client = HttpClient();
    final request = await client.getUrl(
      Uri.parse('http://127.0.0.1:${server.port}/video'),
    );
    if (range != null) {
      request.headers.set(HttpHeaders.rangeHeader, range);
    }
    return request.close();
  }

  test('retourne 200 et le fichier complet sans Range', () async {
    final response = await get();
    expect(response.statusCode, HttpStatus.ok);
    final body = await response.fold<List<int>>(<int>[], (
      bytes,
      chunk,
    ) => bytes..addAll(chunk));
    expect(body.length, 1024);
  });

  test('retourne 206 avec le bon contenu pour une plage', () async {
    final response = await get(range: 'bytes=100-199');
    expect(response.statusCode, HttpStatus.partialContent);
    expect(
      response.headers.value(HttpHeaders.contentRangeHeader),
      'bytes 100-199/1024',
    );
    final body = await response.fold<List<int>>(<int>[], (
      bytes,
      chunk,
    ) => bytes..addAll(chunk));
    expect(body.length, 100);
    expect(body.first, 100);
  });

  test('gère une plage ouverte', () async {
    final response = await get(range: 'bytes=900-');
    expect(response.statusCode, HttpStatus.partialContent);
    expect(
      response.headers.value(HttpHeaders.contentRangeHeader),
      'bytes 900-1023/1024',
    );
    final body = await response.fold<List<int>>(<int>[], (
      bytes,
      chunk,
    ) => bytes..addAll(chunk));
    expect(body.length, 124);
  });
}
