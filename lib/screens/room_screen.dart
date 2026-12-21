import 'package:material_ui/material_ui.dart';

import '../models/room.dart';
import '../services/local_host_socket_service.dart';
import '../services/room_socket_service.dart';
import '../services/supabase_room_socket.dart';
import '../services/youtube_service.dart';
import 'host_local_screen.dart';
import 'viewer_screen.dart';

class RoomScreen extends StatefulWidget {
  const RoomScreen({
    super.key,
    required this.room,
    required this.socketService,
  });

  final Room room;
  final RoomSocket socketService;

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  @override
  void dispose() {
    final socket = widget.socketService;
    if (socket is LocalHostSocketService || socket is SupabaseRoomSocket) {
      socket.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final room = widget.room;
    final socket = widget.socketService;
    return Scaffold(
      appBar: AppBar(title: Text('Salon ${room.id}')),
      body: AnimatedBuilder(
        animation: socket,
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
                if (socket is LocalHostSocketService) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Adresse pour les spectateurs : ${socket.hostAddress}',
                  ),
                ],
                const Divider(height: 32),
                Text('Connexion : ${socket.status.name}'),
                const SizedBox(height: 8),
                Text('Événements reçus : ${socket.events.length}'),
                const SizedBox(height: 8),
                ...socket.events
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
                                builder: (_) =>
                                    HostLocalScreen(socket: socket),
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
                                    ViewerScreen(socket: socket),
                              ),
                            );
                          },
                          icon: const Icon(Icons.play_circle),
                          label: const Text('Rejoindre la diffusion'),
                        )
                else
                  room.isHost
                      ? FilledButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => HostLocalScreen(
                                  socket: socket,
                                  title: 'Publication en ligne',
                                  mediaPublisher: (filePath) async {
                                    final youtube =
                                        await YoutubeService.create();
                                    final token =
                                        await youtube.signInAndGetToken();
                                    return youtube.uploadVideo(
                                      filePath,
                                      token,
                                    );
                                  },
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.cloud_upload),
                          label: const Text('Publier et diffuser'),
                        )
                      : FilledButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    ViewerScreen(socket: socket),
                              ),
                            );
                          },
                          icon: const Icon(Icons.play_circle),
                          label: const Text('Regarder la diffusion'),
                        ),
              ],
            ),
          );
        },
      ),
    );
  }
}
