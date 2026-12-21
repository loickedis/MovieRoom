import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../services/local_playback_service.dart';
import '../services/room_socket_service.dart';

class ViewerScreen extends StatefulWidget {
  const ViewerScreen({super.key, required this.socket});

  final RoomSocketService socket;

  @override
  State<ViewerScreen> createState() => _ViewerScreenState();
}

class _ViewerScreenState extends State<ViewerScreen> {
  late final LocalPlaybackService _playback;

  @override
  void initState() {
    super.initState();
    _playback = LocalPlaybackService(socket: widget.socket, isHost: false);
  }

  @override
  void dispose() {
    _playback.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Diffusion')),
      body: AnimatedBuilder(
        animation: _playback,
        builder: (context, _) {
          final video = _playback.videoController;
          final status = _playback.status;
          final showVideo =
              video != null && video.value.isInitialized &&
              (status == LocalPlaybackStatus.playing ||
                  status == LocalPlaybackStatus.paused);
          return Column(
            children: [
              Expanded(
                child: showVideo
                    ? Center(
                        child: AspectRatio(
                          aspectRatio: video.value.aspectRatio,
                          child: VideoPlayer(video),
                        ),
                      )
                    : Center(
                        child: Text(_waitingText(status)),
                      ),
              ),
              if (status == LocalPlaybackStatus.error)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Erreur : ${_playback.error}',
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              if (showVideo && status == LocalPlaybackStatus.paused)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('En pause'),
                ),
            ],
          );
        },
      ),
    );
  }

  String _waitingText(LocalPlaybackStatus status) {
    switch (status) {
      case LocalPlaybackStatus.countdown:
        return 'Départ dans ${_playback.countdownRemaining} s';
      case LocalPlaybackStatus.playing:
        return 'Chargement de la diffusion…';
      default:
        return 'En attente du film…';
    }
  }
}
