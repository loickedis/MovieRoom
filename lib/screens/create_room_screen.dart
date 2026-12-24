import 'package:material_ui/material_ui.dart';

import '../models/room.dart';
import '../services/supabase_service.dart';
import '../services/local_host_socket_service.dart';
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
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _pseudoController.dispose();
    super.dispose();
  }

  Future<void> _createRoom() async {
    final pseudo = _pseudoController.text.trim();
    if (_busy) {
      return;
    }
    if (pseudo.isEmpty) {
      setState(() => _error = 'Entre un pseudo pour continuer');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_mode == RoomMode.local) {
        final room = Room(
          id: generateRoomId(),
          secretCode: generateSecretCode(),
          mode: RoomMode.local,
          isHost: true,
          pseudo: pseudo,
        );
        final hostSocket = LocalHostSocketService(
          roomId: room.id,
          secretCode: room.secretCode,
        );
        await hostSocket.start();
        if (!mounted) {
          return;
        }
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) =>
                RoomScreen(room: room, socketService: hostSocket),
          ),
        );
      } else {
        final supabase = await SupabaseService.init();
        final onlineRoom = await supabase.createRoom(pseudo);
        final room = onlineRoom.toRoom(isHost: true, pseudo: pseudo);
        final socket = await supabase.connectRoom(room.id, pseudo: pseudo);
        if (!mounted) {
          return;
        }
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) =>
                RoomScreen(room: room, socketService: socket),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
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
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  _error!,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            _busy
                ? const CircularProgressIndicator()
                : FilledButton(
                    onPressed: _createRoom,
                    child: const Text('Créer le salon'),
                  ),
          ],
        ),
      ),
    );
  }
}
