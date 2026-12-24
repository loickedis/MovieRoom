import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

import '../services/media_player_controller.dart';

class MediaPlayerView extends StatelessWidget {
  const MediaPlayerView({super.key, required this.media});

  final MediaPlayerController media;

  @override
  Widget build(BuildContext context) {
    if (media is YoutubeMediaController) {
      final controller = (media as YoutubeMediaController).youtubeController;
      if (controller == null) {
        return const SizedBox();
      }
      return YoutubePlayer(
        controller: controller,
        aspectRatio: media.aspectRatio,
      );
    }
    if (media is VideoMediaController) {
      final controller = (media as VideoMediaController).videoController;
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
}
