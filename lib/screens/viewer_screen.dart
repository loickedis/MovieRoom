import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

import '../services/local_playback_service.dart';
import '../services/media_player_controller.dart';
import '../services/room_socket_service.dart';

class ViewerScreen extends StatefulWidget {
  const ViewerScreen({super.key, required this.socket});

  final RoomSocket socket;

  @override
  State<ViewerScreen> createState() => _ViewerScreenState();
}

class _ViewerScreenState extends State<ViewerScreen> {
  late final LocalPlaybackService _playback;
  final _commentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _playback = LocalPlaybackService(socket: widget.socket, isHost: false);
  }

  @override
  void dispose() {
    _commentController.dispose();
    _playback.dispose();
    super.dispose();
  }

  void _sendComment() {
    final media = _playback.mediaController;
    final position = media != null && media.isInitialized
        ? media.position.inMilliseconds
        : 0;
    _playback.sendComment(position, _commentController.text);
    _commentController.clear();
  }

  String _formatPosition(int milliseconds) {
    final duration = Duration(milliseconds: milliseconds);
    final minutes = duration.inMinutes.toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Widget _buildPlayer(MediaPlayerController media) {
    if (media is YoutubeMediaController) {
      final controller = media.youtubeController;
      if (controller == null) {
        return const SizedBox();
      }
      return YoutubePlayer(
        controller: controller,
        aspectRatio: media.aspectRatio,
      );
    }
    if (media is VideoMediaController) {
      final controller = media.videoController;
      if (controller == null) {
        return const SizedBox();
      }
      return AspectRatio(
        aspectRatio: media.aspectRatio,
        child: VideoPlayer(controller),
      );
    }
    return const SizedBox();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Diffusion')),
      body: SafeArea(
        child: AnimatedBuilder(
        animation: _playback,
        builder: (context, _) {
          final media = _playback.mediaController;
          final status = _playback.status;
          final showVideo =
              media != null &&
              media.isInitialized &&
              (status == LocalPlaybackStatus.playing ||
                  status == LocalPlaybackStatus.paused);
          return Column(
            children: [
              Expanded(
                child: showVideo
                    ? Center(child: _buildPlayer(media))
                    : Center(child: Text(_waitingText(status))),
              ),
              if (status == LocalPlaybackStatus.error)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    'Erreur : ${_playback.error}',
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              if (_playback.comments.isNotEmpty) ...[
                const Divider(height: 1),
                SizedBox(
                  height:
                      (_playback.comments.length * 56)
                          .clamp(120, 240)
                          .toDouble(),
                  child: ListView(
                    children: [
                      ..._playback.comments.map(
                        (comment) => ListTile(
                          dense: true,
                          title: Text(
                            '${_formatPosition(comment.position)} — ${comment.pseudo}',
                          ),
                          subtitle: Text(comment.text),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
              ],
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _commentController,
                        decoration: const InputDecoration(
                          labelText: 'Commentaire',
                          hintText: 'Publié à la position de lecture',
                        ),
                        onSubmitted: (_) => _sendComment(),
                      ),
                    ),
                    IconButton(
                      onPressed: _sendComment,
                      icon: const Icon(Icons.send),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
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
