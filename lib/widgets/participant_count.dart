import 'package:material_ui/material_ui.dart';

import '../services/room_socket_service.dart';

class ParticipantCountText extends StatelessWidget {
  const ParticipantCountText({super.key, required this.socket});

  final RoomSocket socket;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: socket,
      builder: (context, _) {
        final count = socket.participantCount;
        return Text('Participants : ${count ?? '…'}');
      },
    );
  }
}
