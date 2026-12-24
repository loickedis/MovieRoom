import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import 'local_video_server.dart';
import 'media_player_controller.dart';
import 'room_socket_service.dart';
import '../models/room_comment.dart';

enum LocalPlaybackStatus { idle, ready, countdown, playing, paused, error }

class LocalPlaybackService extends ChangeNotifier {
  LocalPlaybackService({
    required this.socket,
    required this.isHost,
    this.mediaPublisher,
  }) {
    _subscription = socket.messages.listen(_onMessage);
    if (!isHost) {
      _requestTimeSync();
      _timeSyncTimer = Timer.periodic(const Duration(seconds: 30), (_) {
        _requestTimeSync();
      });
    }
  }

  final RoomSocket socket;
  final Future<String?> Function(String filePath)? mediaPublisher;
  final bool isHost;

  late final StreamSubscription<Map<String, Object?>> _subscription;
  Timer? _timeSyncTimer;
  Timer? _countdownTimer;
  Timer? _syncTimer;

  LocalPlaybackStatus _status = LocalPlaybackStatus.idle;
  LocalPlaybackStatus get status => _status;

  LocalVideoServer? _server;
  String? _videoUrl;
  String? get videoUrl => _videoUrl;

  int _countdownSeconds = 5;
  int get countdownSeconds => _countdownSeconds;

  int? _countdownRemaining;
  int? get countdownRemaining => _countdownRemaining;

  DateTime? _startAt;
  int _offsetMs = 0;
  int _generation = 0;

  Duration _position = Duration.zero;
  Duration get position => _position;

  String? _error;
  String? get error => _error;

  final List<RoomComment> _comments = [];
  List<RoomComment> get comments => List.unmodifiable(_comments);

  void sendComment(int positionMs, String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return;
    }
    socket.sendJson({
      'type': 'comment',
      'position': positionMs,
      'text': trimmed,
    });
  }

  MediaPlayerController? _media;
  MediaPlayerController? get mediaController => _media;

  DateTime _hostNow() {
    final now = DateTime.now().toUtc();
    return isHost ? now : now.add(Duration(milliseconds: _offsetMs));
  }

  void setCountdownSeconds(int value) {
    _countdownSeconds = value;
    notifyListeners();
  }

  Future<void> pickFile() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['mp4', 'mkv', 'wav', 'm4v', 'mov', 'avi'],
    );
    final path = file?.path;
    if (path == null) {
      return;
    }
    try {
      if (mediaPublisher != null) {
        final url = await mediaPublisher!(path);
        if (url == null) {
          return;
        }
        _videoUrl = url;
      } else {
        await _server?.close();
        _server = await LocalVideoServer.start(File(path));
        _videoUrl = _server!.url;
      }
      _error = null;
      _setStatus(LocalPlaybackStatus.ready);
    } catch (error) {
      _error = error.toString();
      _setStatus(LocalPlaybackStatus.error);
    }
  }

  void startCountdown() {
    if (_videoUrl == null || _status == LocalPlaybackStatus.countdown) {
      return;
    }
    final startAt = DateTime.now()
        .toUtc()
        .add(Duration(seconds: _countdownSeconds));
    _startAt = startAt;
    _position = Duration.zero;
    socket.sendJson({
      'type': 'countdown',
      'seconds': _countdownSeconds,
      'start_at': startAt.toIso8601String(),
    });
    _setStatus(LocalPlaybackStatus.countdown);
    _startCountdownTicker(startAt);
  }

  void pause() {
    if (_status != LocalPlaybackStatus.playing) {
      return;
    }
    _position = _hostPosition();
    socket.sendJson({
      'type': 'pause',
      'position': _position.inMilliseconds,
    });
    _syncTimer?.cancel();
    _media?.pause();
    _setStatus(LocalPlaybackStatus.paused);
  }

  void resume() {
    if (_status != LocalPlaybackStatus.paused || _videoUrl == null) {
      return;
    }
    final startAt = DateTime.now().toUtc().subtract(_position);
    _startAt = startAt;
    socket.sendJson({
      'type': 'play',
      'url': _videoUrl,
      'start_at': startAt.toIso8601String(),
    });
    if (isHost) {
      _startVideo(_videoUrl!, startAt);
    } else {
      _media?.play();
    }
    _setStatus(LocalPlaybackStatus.playing);
    _startSyncTimer();
  }

  void stop() {
    _generation++;
    _countdownTimer?.cancel();
    _syncTimer?.cancel();
    _countdownRemaining = null;
    _startAt = null;
    _position = Duration.zero;
    if (isHost) {
      socket.sendJson({'type': 'stop'});
    }
    _media?.dispose();
    _media = null;
    _setStatus(_videoUrl == null
        ? LocalPlaybackStatus.idle
        : LocalPlaybackStatus.ready);
  }

  Duration _hostPosition() {
    final startAt = _startAt;
    if (startAt == null) {
      return Duration.zero;
    }
    if (_status == LocalPlaybackStatus.paused) {
      return _position;
    }
    final value = _hostNow().difference(startAt);
    return value.isNegative ? Duration.zero : value;
  }

  void _startCountdownTicker(DateTime startAt) {
    _countdownTimer?.cancel();
    _updateCountdownRemaining(startAt);
    _countdownTimer = Timer.periodic(const Duration(milliseconds: 200), (_) {
      _updateCountdownRemaining(startAt);
      if (_countdownRemaining == 0) {
        _countdownTimer?.cancel();
        _countdownRemaining = null;
        if (isHost && _status == LocalPlaybackStatus.countdown) {
          _broadcastPlay();
        }
        notifyListeners();
      }
    });
  }

  void _updateCountdownRemaining(DateTime startAt) {
    final remaining = startAt.difference(_hostNow()).inMilliseconds;
    _countdownRemaining = remaining <= 0 ? 0 : (remaining / 1000).ceil();
  }

  void _broadcastPlay() {
    final startAt = _startAt;
    final url = _videoUrl;
    if (startAt == null || url == null) {
      return;
    }
    socket.sendJson({
      'type': 'play',
      'url': url,
      'start_at': startAt.toIso8601String(),
    });
    _setStatus(LocalPlaybackStatus.playing);
    _startSyncTimer();
    if (isHost) {
      _startVideo(url, startAt);
    }
  }

  void _startSyncTimer() {
    _syncTimer?.cancel();
    _syncTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_status != LocalPlaybackStatus.playing) {
        return;
      }
      socket.sendJson({
        'type': 'sync',
        'position': _hostPosition().inMilliseconds,
        'server_time': DateTime.now().toUtc().toIso8601String(),
      });
    });
  }

  int? _lastTimeSyncT0;

  void _requestTimeSync() {
    final t0 = DateTime.now().millisecondsSinceEpoch;
    _lastTimeSyncT0 = t0;
    socket.sendJson({
      'type': 'time_sync',
      'client_t0': t0,
    });
  }

  void _onTimeSyncResponse(Map<String, Object?> message) {
    final clientT0 = message['client_t0'] as int?;
    final hostT1 = message['host_t1'] as int?;
    if (clientT0 == null || hostT1 == null || clientT0 != _lastTimeSyncT0) {
      return;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final rtt = now - clientT0;
    _offsetMs = hostT1 - clientT0 - (rtt ~/ 2);
    notifyListeners();
  }

  void _onMessage(Map<String, Object?> message) {
    final type = message['type'];
    if (type == 'time_sync') {
      if (isHost) {
        socket.sendJson({
          'type': 'time_sync_response',
          'client_t0': message['client_t0'],
          'host_t1': DateTime.now().toUtc().millisecondsSinceEpoch,
        });
      }
      return;
    }
    if (type == 'comment') {
      _comments.add(RoomComment.fromJson(message));
      notifyListeners();
      return;
    }
    if (isHost) {
      return;
    }
    switch (type) {
      case 'time_sync_response':
        _onTimeSyncResponse(message);
      case 'countdown':
        _generation++;
        _countdownTimer?.cancel();
        _startAt = DateTime.parse(message['start_at'] as String);
        _countdownSeconds = message['seconds'] as int? ?? 5;
        _setStatus(LocalPlaybackStatus.countdown);
        _startCountdownTicker(_startAt!);
      case 'play':
        _countdownTimer?.cancel();
        _countdownRemaining = null;
        _startAt = DateTime.parse(message['start_at'] as String);
        _setStatus(LocalPlaybackStatus.playing);
        _startVideo(message['url'] as String, _startAt!);
      case 'pause':
        _media?.pause();
        _setStatus(LocalPlaybackStatus.paused);
      case 'stop':
        stop();
      case 'sync':
        _onSync(message);
    }
  }

  Future<void> _startVideo(String url, DateTime startAt) async {
    final generation = ++_generation;
    final delay = startAt.difference(_hostNow()).inMilliseconds;
    if (delay > 0) {
      await Future<void>.delayed(Duration(milliseconds: delay));
      if (generation != _generation) {
        return;
      }
    }
    try {
      _media ??= MediaPlayerController.forUrl(url);
      if (!_media!.isInitialized) {
        await _media!.initialize(url);
      }
      if (generation != _generation) {
        return;
      }
      final position = _hostNow().difference(startAt);
      if (!position.isNegative && position > Duration.zero) {
        await _media!.seekTo(position);
      }
      await _media!.play();
      _setStatus(LocalPlaybackStatus.playing);
    } catch (error) {
      _error = error.toString();
      _setStatus(LocalPlaybackStatus.error);
    }
  }

  void _onSync(Map<String, Object?> message) {
    final media = _media;
    if (media == null || !media.isInitialized) {
      return;
    }
    final positionMs = message['position'] as int?;
    final serverTime = message['server_time'] as String?;
    if (positionMs == null || serverTime == null) {
      return;
    }
    final sentAt = DateTime.parse(serverTime);
    final expected =
        Duration(milliseconds: positionMs) + _hostNow().difference(sentAt);
    final difference = (expected - media.position).inMilliseconds.abs();
    if (difference > 250) {
      media.seekTo(expected.isNegative ? Duration.zero : expected);
    }
  }

  void _setStatus(LocalPlaybackStatus value) {
    _status = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _generation++;
    _subscription.cancel();
    _timeSyncTimer?.cancel();
    _countdownTimer?.cancel();
    _syncTimer?.cancel();
    _media?.dispose();
    _server?.close();
    super.dispose();
  }
}
