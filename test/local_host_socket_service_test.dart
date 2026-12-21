import 'package:flutter_test/flutter_test.dart';
import 'package:movie_room/services/local_host_socket_service.dart';
import 'package:movie_room/services/room_socket_service.dart';

void main() {
  test('relais des messages et validation du code secret', () async {
    final host = LocalHostSocketService(
      roomId: 'ROOM1234',
      secretCode: 'CODE12',
    );
    await host.start();

    final hostReceived = <Map<String, Object?>>[];
    final hostSub = host.messages.listen(hostReceived.add);

    final client = RoomSocketService(
      serverUrl: 'ws://127.0.0.1:${host.port}',
    );
    await client.connect();
    final clientReceived = <Map<String, Object?>>[];
    final clientSub = client.messages.listen(clientReceived.add);

    client.sendJson({
      'type': 'join_local',
      'room_id': 'ROOM1234',
      'code': 'CODE12',
      'pseudo': 'Alice',
    });
    await Future<void>.delayed(const Duration(milliseconds: 300));

    host.sendJson({'type': 'countdown', 'seconds': 5});
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(
      clientReceived.any((message) => message['type'] == 'countdown'),
      isTrue,
    );

    client.sendJson({'type': 'time_sync', 'client_t0': 1});
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(
      hostReceived.any((message) => message['type'] == 'time_sync'),
      isTrue,
    );

    final badClient = RoomSocketService(
      serverUrl: 'ws://127.0.0.1:${host.port}',
    );
    await badClient.connect();
    badClient.sendJson({
      'type': 'join_local',
      'room_id': 'ROOM1234',
      'code': 'WRONG',
      'pseudo': 'Bob',
    });
    await Future<void>.delayed(const Duration(milliseconds: 300));

    host.sendJson({'type': 'stop'});
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(
      clientReceived.any((message) => message['type'] == 'stop'),
      isTrue,
    );

    await hostSub.cancel();
    await clientSub.cancel();
    client.dispose();
    badClient.dispose();
    await host.close();
  });
}
