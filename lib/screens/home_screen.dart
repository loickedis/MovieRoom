import 'package:material_ui/material_ui.dart';

import '../services/room_socket_service.dart';
import 'create_room_screen.dart';
import 'join_room_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.socketService});

  final RoomSocketService socketService;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'MovieRoom',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                const Text('Regardez des films en synchronisé, entre amis.'),
                const SizedBox(height: 32),
                FilledButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          CreateRoomScreen(socketService: socketService),
                    ),
                  ),
                  icon: const Icon(Icons.add),
                  label: const Text('Créer un salon'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          JoinRoomScreen(socketService: socketService),
                    ),
                  ),
                  icon: const Icon(Icons.group_add),
                  label: const Text('Rejoindre un salon'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
