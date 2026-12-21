import 'package:material_ui/material_ui.dart';

import '../models/room.dart';
import '../services/room_socket_service.dart';
import 'host_local_screen.dart';
import 'viewer_screen.dart';

class RoomScreen extends StatelessWidget {
  const RoomScreen({
    super.key,
    required this.room,
    required this.socketService,
  });

  final Room room;
  final RoomSocketService socketService;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Salon ${room.id}')),
      body: AnimatedBuilder(
        animation: socketService,
        builder: (context, _) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: ListView(
              children: [
                Text('Pseudo : ${room.pseudo}'),
                const SizedBox(height: 8),
                Text(
                  'Mode : ${room.mode == RoomMode.local ? 'Local (Wi-Fi)' : 'En ligne'}',
                ),
                const SizedBox(height: 8),
                Text('Code secret : ${room.secretCode}'),
                const SizedBox(height: 8),
                Text('Limite de membres : ${room.memberLimit}'),
                const SizedBox(height: 8),
                Text(
                  room.isHost
                      ? 'Tu es l’hôte du salon'
                      : 'Tu as rejoint le salon',
                ),
                const Divider(height: 32),
                Text('Connexion WebSocket : ${socketService.status.name}'),
                const SizedBox(height: 8),
                Text('Événements reçus : ${socketService.events.length}'),
                const SizedBox(height: 8),
                ...socketService.events
                    .take(10)
                    .map(
                      (event) => Text(
                        event,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                const Divider(height: 32),
                if (room.mode == RoomMode.local)
                  room.isHost
                      ? FilledButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => HostLocalScreen(
                                  socket: socketService,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.cast),
                          label: const Text('Ouvrir la diffusion locale'),
                        )
                      : FilledButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    ViewerScreen(socket: socketService),
                              ),
                            );
                          },
                          icon: const Icon(Icons.play_circle),
                          label: const Text('Rejoindre la diffusion'),
                        ),
              ],
            ),
          );
        },
      ),
    );
  }
}
