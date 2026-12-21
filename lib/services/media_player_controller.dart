import 'dart:async';

import 'package:video_player/video_player.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

abstract class MediaPlayerController {
  const MediaPlayerController();

  Future<void> initialize(String url);
  Future<void> play();
  Future<void> pause();
  Future<void> seekTo(Duration position);
  Duration get position;
  bool get isInitialized;
  double get aspectRatio;
  void dispose();

  factory MediaPlayerController.forUrl(String url) {
    final host = Uri.parse(url).host;
    if (host.contains('youtube.com') || host == 'youtu.be') {
      return YoutubeMediaController();
    }
    return VideoMediaController();
  }
}

class VideoMediaController extends MediaPlayerController {
  VideoPlayerController? _controller;

  VideoPlayerController? get videoController => _controller;

  @override
  Future<void> initialize(String url) async {
    _controller = VideoPlayerController.networkUrl(Uri.parse(url));
    await _controller!.initialize();
  }

  @override
  Future<void> play() => _controller!.play();

  @override
  Future<void> pause() => _controller!.pause();

  @override
  Future<void> seekTo(Duration position) => _controller!.seekTo(position);

  @override
  Duration get position => _controller?.value.position ?? Duration.zero;

  @override
  bool get isInitialized => _controller?.value.isInitialized ?? false;

  @override
  double get aspectRatio => _controller?.value.aspectRatio ?? 16 / 9;

  @override
  void dispose() => _controller?.dispose();
}

class YoutubeMediaController extends MediaPlayerController {
  YoutubePlayerController? _controller;
  StreamSubscription<YoutubeVideoState>? _subscription;
  Duration _position = Duration.zero;

  YoutubePlayerController? get youtubeController => _controller;

  @override
  Future<void> initialize(String url) async {
    final videoId = parseYoutubeVideoId(url);
    if (videoId.isEmpty) {
      throw Exception('URL YouTube invalide');
    }
    _controller = YoutubePlayerController.fromVideoId(
      videoId: videoId,
      autoPlay: false,
    );
    _subscription = _controller!.videoStateStream.listen((state) {
      _position = state.position;
    });
    final stopwatch = Stopwatch()..start();
    while (!_controller!.value.isReady) {
      if (stopwatch.elapsed.inSeconds > 30) {
        throw Exception('Lecteur YouTube non initialisé');
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  @override
  Future<void> play() async {
    _controller?.playVideo();
  }

  @override
  Future<void> pause() async {
    _controller?.pauseVideo();
  }

  @override
  Future<void> seekTo(Duration position) async {
    _position = position;
    _controller?.seekTo(seconds: position.inMilliseconds / 1000);
  }

  @override
  Duration get position => _position;

  @override
  bool get isInitialized => _controller?.value.isReady ?? false;

  @override
  double get aspectRatio => 16 / 9;

  @override
  void dispose() {
    _subscription?.cancel();
    _controller?.close();
  }
}

String parseYoutubeVideoId(String url) {
  final uri = Uri.parse(url);
  if (uri.host == 'youtu.be') {
    return uri.pathSegments.isEmpty ? '' : uri.pathSegments.first;
  }
  return uri.queryParameters['v'] ?? '';
}
