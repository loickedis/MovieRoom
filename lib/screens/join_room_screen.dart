import 'package:material_ui/material_ui.dart';

import '../models/room.dart';
import '../services/room_socket_service.dart';
import 'room_screen.dart';

class JoinRoomScreen extends StatefulWidget {
  const JoinRoomScreen({super.key, required this.socketService});

  final RoomSocketService socketService;

  @override
  State<JoinRoomScreen> createState() => _JoinRoomScreenState();
}

class _JoinRoomScreenState extends State<JoinRoomScreen> {
  final _pseudoController = TextEditingController();
  final _roomIdController = TextEditingController();
  final _secretCodeController = TextEditingController();
  RoomMode _mode = RoomMode.local;

  @override
  void dispose() {
    _pseudoController.dispose();
    _roomIdController.dispose();
    _secretCodeController.dispose();
    super.dispose();
  }

  Future<void> _joinRoom() async {
    final pseudo = _pseudoController.text.trim();
    final roomId = _roomIdController.text.trim().toUpperCase();
    final secretCode = _secretCodeController.text.trim().toUpperCase();
    if (pseudo.isEmpty || roomId.isEmpty || secretCode.isEmpty) {
      return;
    }
    final room = Room(
      id: roomId,
      secretCode: secretCode,
      mode: _mode,
      isHost: false,
      pseudo: pseudo,
    );
    await widget.socketService.connect();
    widget.socketService.sendJson({
      'type': 'join_room',
      'room_id': roomId,
      'code': secretCode,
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
      appBar: AppBar(title: const Text('Rejoindre un salon')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            TextField(
              controller: _pseudoController,
              decoration: const InputDecoration(labelText: 'Pseudo'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _roomIdController,
              decoration: const InputDecoration(labelText: 'ID du salon'),
              textCapitalization: TextCapitalization.characters,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _secretCodeController,
              decoration: const InputDecoration(labelText: 'Code secret'),
              textCapitalization: TextCapitalization.characters,
              obscureText: true,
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
              onPressed: _joinRoom,
              child: const Text('Rejoindre le salon'),
            ),
          ],
        ),
      ),
    );
  }
}
