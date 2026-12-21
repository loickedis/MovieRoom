import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

enum RoomSocketStatus { disconnected, connecting, connected, error }

class RoomSocketService extends ChangeNotifier {
  RoomSocketService({required this.serverUrl});

  final String serverUrl;

  RoomSocketStatus _status = RoomSocketStatus.disconnected;
  RoomSocketStatus get status => _status;

  WebSocket? _socket;
  StreamSubscription<dynamic>? _subscription;

  final List<String> _events = [];
  List<String> get events => List.unmodifiable(_events);

  final StreamController<Map<String, Object?>> _messages =
      StreamController<Map<String, Object?>>.broadcast();
  Stream<Map<String, Object?>> get messages => _messages.stream;

  Future<void> connect() async {
    if (_status == RoomSocketStatus.connected ||
        _status == RoomSocketStatus.connecting) {
      return;
    }
    _setStatus(RoomSocketStatus.connecting);
    try {
      final socket = await WebSocket.connect(serverUrl);
      _socket = socket;
      _subscription = socket.listen(
        _onData,
        onError: _onError,
        onDone: _onDone,
      );
      _setStatus(RoomSocketStatus.connected);
    } catch (_) {
      _setStatus(RoomSocketStatus.error);
    }
  }

  void sendJson(Map<String, Object?> message) {
    final socket = _socket;
    if (socket == null || _status != RoomSocketStatus.connected) {
      return;
    }
    socket.add(jsonEncode(message));
  }

  void _onData(Object? data) {
    _events.add(data.toString());
    if (data is String) {
      try {
        final decoded = jsonDecode(data);
        if (decoded is Map<String, Object?>) {
          _messages.add(decoded);
        }
      } catch (_) {}
    }
    notifyListeners();
  }

  void _onError(Object error) {
    _setStatus(RoomSocketStatus.error);
  }

  void _onDone() {
    _setStatus(RoomSocketStatus.disconnected);
  }

  void _setStatus(RoomSocketStatus value) {
    _status = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _socket?.close();
    _messages.close();
    super.dispose();
  }
}
