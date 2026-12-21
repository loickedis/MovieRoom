import 'package:material_ui/material_ui.dart';

import '../models/room.dart';
import '../services/room_socket_service.dart';
import 'room_screen.dart';

class CreateRoomScreen extends StatefulWidget {
  const CreateRoomScreen({super.key, required this.socketService});

  final RoomSocketService socketService;

  @override
  State<CreateRoomScreen> createState() => _CreateRoomScreenState();
}

class _CreateRoomScreenState extends State<CreateRoomScreen> {
  final _pseudoController = TextEditingController();
  RoomMode _mode = RoomMode.local;

  @override
  void dispose() {
    _pseudoController.dispose();
    super.dispose();
  }

  Future<void> _createRoom() async {
    final pseudo = _pseudoController.text.trim();
    if (pseudo.isEmpty) {
      return;
    }
    final room = Room(
      id: generateRoomId(),
      secretCode: generateSecretCode(),
      mode: _mode,
      isHost: true,
      pseudo: pseudo,
    );
    await widget.socketService.connect();
    widget.socketService.sendJson({
      'type': 'create_room',
      'pseudo': pseudo,
      'mode': _mode.name,
    });
    if (!mounted) {
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) =>
            RoomScreen(room: room, socketService: widget.socketService),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Créer un salon')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            TextField(
              controller: _pseudoController,
              decoration: const InputDecoration(labelText: 'Pseudo'),
            ),
            const SizedBox(height: 16),
            SegmentedButton<RoomMode>(
              segments: const [
                ButtonSegment(
                  value: RoomMode.local,
                  label: Text('Local'),
                  icon: Icon(Icons.wifi),
                ),
                ButtonSegment(
                  value: RoomMode.online,
                  label: Text('En ligne'),
                  icon: Icon(Icons.cloud),
                ),
              ],
              selected: {_mode},
              onSelectionChanged: (selection) {
                setState(() => _mode = selection.first);
              },
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _createRoom,
              child: const Text('Créer le salon'),
            ),
          ],
        ),
      ),
    );
  }
}
