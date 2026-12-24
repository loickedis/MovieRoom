import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

enum RoomSocketStatus { disconnected, connecting, connected, error }

abstract class RoomSocket extends ChangeNotifier {
  RoomSocketStatus get status;
  List<String> get events;
  Stream<Map<String, Object?>> get messages;
  int? get participantCount => null;
  void sendJson(Map<String, Object?> message);
}

class RoomSocketService extends RoomSocket {
  RoomSocketService({required this.serverUrl});

  final String serverUrl;

  RoomSocketStatus _status = RoomSocketStatus.disconnected;
  @override
  RoomSocketStatus get status => _status;

  WebSocket? _socket;
  StreamSubscription<dynamic>? _subscription;

  final List<String> _events = [];
  @override
  List<String> get events => List.unmodifiable(_events);

  int? _participantCount;
  @override
  int? get participantCount => _participantCount;

  final StreamController<Map<String, Object?>> _messages =
      StreamController<Map<String, Object?>>.broadcast();
  @override
  Stream<Map<String, Object?>> get messages => _messages.stream;

  Future<void> connect({String? url}) async {
    if (_status == RoomSocketStatus.connected ||
        _status == RoomSocketStatus.connecting) {
      return;
    }
    _setStatus(RoomSocketStatus.connecting);
    WebSocket? socket;
    try {
      socket = await WebSocket.connect(url ?? serverUrl)
          .timeout(const Duration(seconds: 10));
      _socket = socket;
      _subscription = socket.listen(
        _onData,
        onError: _onError,
        onDone: _onDone,
      );
      _setStatus(RoomSocketStatus.connected);
    } catch (error) {
      await socket?.close();
      _socket = null;
      _setStatus(RoomSocketStatus.error);
      throw Exception('Connexion impossible : $error');
    }
  }

  Future<void> joinLocal({
    required String roomId,
    required String code,
    required String pseudo,
    String? url,
  }) async {
    await connect(url: url);
    final completer = Completer<void>();
    late final StreamSubscription<Map<String, Object?>> subscription;
    void onStatusChanged() {
      if (_status == RoomSocketStatus.error ||
          _status == RoomSocketStatus.disconnected) {
        if (!completer.isCompleted) {
          completer.completeError(
            Exception('Connexion refusée ou code de salon invalide'),
          );
        }
      }
    }
    addListener(onStatusChanged);
    subscription = _messages.stream.listen((message) {
      if (message['type'] == 'peer_joined' && !completer.isCompleted) {
        completer.complete();
      }
    });
    sendJson({
      'type': 'join_local',
      'room_id': roomId,
      'code': code,
      'pseudo': pseudo,
    });
    try {
      await completer.future.timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw Exception('Le salon ne répond pas : adresse ou code invalide');
        },
      );
    } finally {
      await subscription.cancel();
      removeListener(onStatusChanged);
    }
  }

  @override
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
      final message = _decode(data);
      if (message != null) {
        if (message['type'] == 'participants') {
          _participantCount = message['count'] as int?;
        }
        _messages.add(message);
      }
    }
    notifyListeners();
  }

  static Map<String, Object?>? _decode(String data) {
    try {
      final decoded = jsonDecode(data);
      if (decoded is Map<String, Object?>) {
        return decoded;
      }
    } catch (_) {}
    return null;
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
