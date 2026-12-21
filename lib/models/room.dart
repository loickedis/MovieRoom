import 'dart:math';

import '../config.dart';

enum RoomMode { local, online }

class Room {
  const Room({
    required this.id,
    required this.secretCode,
    required this.mode,
    required this.isHost,
    required this.pseudo,
  });

  final String id;
  final String secretCode;
  final RoomMode mode;
  final bool isHost;
  final String pseudo;

  int get memberLimit => switch (mode) {
    RoomMode.local => AppConfig.localRoomMemberLimit,
    RoomMode.online => AppConfig.onlineRoomMemberLimit,
  };
}

String generateRoomId() => _randomCode(8);

String generateSecretCode() => _randomCode(6);

String _randomCode(int length) {
  const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final random = Random.secure();
  return String.fromCharCodes(
    List.generate(
      length,
      (_) => alphabet.codeUnitAt(random.nextInt(alphabet.length)),
    ),
  );
}
