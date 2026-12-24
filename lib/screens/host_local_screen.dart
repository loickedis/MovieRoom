import 'package:material_ui/material_ui.dart';

import '../services/local_playback_service.dart';
import '../services/room_socket_service.dart';
import '../widgets/media_player_view.dart';
import '../widgets/participant_count.dart';
class HostLocalScreen extends StatefulWidget {
  const HostLocalScreen({
    super.key,
    required this.socket,
    this.mediaPublisher,
    this.title = 'Diffusion locale',
  });

  final RoomSocket socket;
  final Future<String?> Function(String filePath)? mediaPublisher;
  final String title;

  @override
  State<HostLocalScreen> createState() => _HostLocalScreenState();
}

class _HostLocalScreenState extends State<HostLocalScreen> {
  late final LocalPlaybackService _playback;

  @override
  void initState() {
    super.initState();
    _playback = LocalPlaybackService(
      socket: widget.socket,
      isHost: true,
      mediaPublisher: widget.mediaPublisher,
    );
  }

  @override
  void dispose() {
    _playback.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: AnimatedBuilder(
        animation: _playback,
        builder: (context, _) {
          final status = _playback.status;
          final media = _playback.mediaController;
          return Padding(
            padding: const EdgeInsets.all(24),
            child: ListView(
              children: [
                ParticipantCountText(socket: widget.socket),
                const SizedBox(height: 16),
                if (media != null && media.isInitialized) ...[
                  MediaPlayerView(media: media),
                  const SizedBox(height: 16),
                ],
                Text(
                  _playback.videoUrl ?? 'Aucun film sélectionné',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _playback.pickFile,
                  icon: const Icon(Icons.perm_media),
                  label: const Text('Choisir un film'),
                ),
                const SizedBox(height: 24),
                const Text('Compte à rebours avant diffusion'),
                const SizedBox(height: 8),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 5, label: Text('5 s')),
                    ButtonSegment(value: 10, label: Text('10 s')),
                    ButtonSegment(value: 30, label: Text('30 s')),
                  ],
                  selected: {_playback.countdownSeconds},
                  onSelectionChanged: status == LocalPlaybackStatus.countdown
                      ? null
                      : (selection) =>
                            _playback.setCountdownSeconds(selection.first),
                ),
                const SizedBox(height: 24),
                if (status == LocalPlaybackStatus.countdown)
                  Text(
                    'Départ dans ${_playback.countdownRemaining} s',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                if (status == LocalPlaybackStatus.playing)
                  const Text('Diffusion en cours'),
                if (status == LocalPlaybackStatus.paused)
                  const Text('Diffusion en pause'),
                if (status == LocalPlaybackStatus.error)
                  Text(
                    'Erreur : ${_playback.error}',
                    style: const TextStyle(color: Colors.red),
                  ),
                const SizedBox(height: 16),
                if (status == LocalPlaybackStatus.ready ||
                    status == LocalPlaybackStatus.idle)
                  FilledButton(
                    onPressed: _playback.videoUrl == null
                        ? null
                        : _playback.startCountdown,
                    child: const Text('Lancer le compte à rebours'),
                  ),
                if (status == LocalPlaybackStatus.playing)
                  OutlinedButton(
                    onPressed: _playback.pause,
                    child: const Text('Pause'),
                  ),
                if (status == LocalPlaybackStatus.paused)
                  FilledButton(
                    onPressed: _playback.resume,
                    child: const Text('Reprendre'),
                  ),
                if (status == LocalPlaybackStatus.playing ||
                    status == LocalPlaybackStatus.paused ||
                    status == LocalPlaybackStatus.countdown)
                  OutlinedButton(
                    onPressed: _playback.stop,
                    child: const Text('Arrêter la diffusion'),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
