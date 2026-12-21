import 'room.dart';

class OnlineRoom {
  const OnlineRoom({required this.id, required this.secretCode});

  final String id;
  final String secretCode;

  Room toRoom({required bool isHost, required String pseudo}) => Room(
    id: id,
    secretCode: secretCode,
    mode: RoomMode.online,
    isHost: isHost,
    pseudo: pseudo,
  );
}
