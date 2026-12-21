import 'package:flutter_test/flutter_test.dart';
import 'package:movie_room/services/local_host_socket_service.dart';
import 'package:movie_room/services/local_playback_service.dart';
import 'package:movie_room/services/room_socket_service.dart';

void main() {
  test('commentaires recus par hote et spectateurs', () async {
    final hostSocket = LocalHostSocketService(
      roomId: 'ROOM1234',
      secretCode: 'CODE12',
    );
    await hostSocket.start();
    final hostPlayback = LocalPlaybackService(
      socket: hostSocket,
      isHost: true,
    );

    final client = RoomSocketService(
      serverUrl: 'ws://127.0.0.1:${hostSocket.port}',
    );
    await client.connect();
    client.sendJson({
      'type': 'join_local',
      'room_id': 'ROOM1234',
      'code': 'CODE12',
      'pseudo': 'Alice',
    });
    await Future<void>.delayed(const Duration(milliseconds: 300));

    final viewerPlayback = LocalPlaybackService(
      socket: client,
      isHost: false,
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));

    viewerPlayback.sendComment(1000, 'Bravo');
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(viewerPlayback.comments.length, 1);
    expect(viewerPlayback.comments.single.text, 'Bravo');
    expect(hostPlayback.comments.length, 1);

    viewerPlayback.sendComment(2000, 'Encore');
    await Future<void>.delayed(const Duration(milliseconds: 300));
    hostPlayback.sendComment(3000, 'Note hote');
    await Future<void>.delayed(const Duration(milliseconds: 300));

    expect(hostPlayback.comments.length, 3);
    expect(viewerPlayback.comments.length, 3);
    expect(viewerPlayback.comments.last.text, 'Note hote');

    viewerPlayback.dispose();
    hostPlayback.dispose();
    client.dispose();
    await hostSocket.close();
  });
}
