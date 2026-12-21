import 'room.dart';

class OnlineRoom {
  const OnlineRoom({
    required this.id,
    required this.secretCode,
    required this.webSocketUrl,
  });

  final String id;
  final String secretCode;
  final String webSocketUrl;

  factory OnlineRoom.fromJson(Map<String, Object?> json) => OnlineRoom(
    id: json['id'] as String,
    secretCode: json['code'] as String,
    webSocketUrl: json['ws_url'] as String,
  );

  Room toRoom({required bool isHost, required String pseudo}) => Room(
    id: id,
    secretCode: secretCode,
    mode: RoomMode.online,
    isHost: isHost,
    pseudo: pseudo,
  );
}
