import 'package:material_ui/material_ui.dart';

import '../models/room.dart';
import '../services/supabase_service.dart';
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
  final _hostAddressController = TextEditingController();
  RoomMode _mode = RoomMode.local;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _pseudoController.dispose();
    _roomIdController.dispose();
    _secretCodeController.dispose();
    _hostAddressController.dispose();
    super.dispose();
  }

  Future<void> _joinRoom() async {
    final pseudo = _pseudoController.text.trim();
    final roomId = _roomIdController.text.trim().toUpperCase();
    final secretCode = _secretCodeController.text.trim().toUpperCase();
    if (_busy) {
      return;
    }
    if (pseudo.isEmpty || roomId.isEmpty || secretCode.isEmpty) {
      setState(() => _error = 'Remplis tous les champs pour continuer');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_mode == RoomMode.local) {
        final address = _hostAddressController.text.trim();
        if (address.isEmpty) {
          setState(() => _error = 'Adresse de l’hôte requise');
          return;
        }
        final room = Room(
          id: roomId,
          secretCode: secretCode,
          mode: RoomMode.local,
          isHost: false,
          pseudo: pseudo,
        );
        final socket = RoomSocketService(serverUrl: 'ws://$address');
        try {
          await socket.joinLocal(
            roomId: roomId,
            code: secretCode,
            pseudo: pseudo,
          );
        } catch (error) {
          socket.dispose();
          rethrow;
        }
        if (!mounted) {
          return;
        }
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => RoomScreen(
              room: room,
              socketService: socket,
            ),
          ),
        );
      } else {
        final supabase = await SupabaseService.init();
        final onlineRoom = await supabase.joinRoom(roomId, secretCode);
        final room = onlineRoom.toRoom(isHost: false, pseudo: pseudo);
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
      appBar: AppBar(title: const Text('Rejoindre un salon')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: ListView(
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
            if (_mode == RoomMode.local) ...[
              const SizedBox(height: 16),
              TextField(
                controller: _hostAddressController,
                decoration: const InputDecoration(
                  labelText: 'Adresse de l’hôte (IP:port)',
                  hintText: '192.168.1.10:34567',
                ),
              ),
            ],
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
                    onPressed: _joinRoom,
                    child: const Text('Rejoindre le salon'),
                  ),
          ],
        ),
      ),
    );
  }
}
