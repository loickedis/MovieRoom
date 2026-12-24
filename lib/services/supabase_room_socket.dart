import 'dart:async';
import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'room_socket_service.dart';

class SupabaseRoomSocket extends RoomSocket {
  SupabaseRoomSocket._(this._client, this.roomId) {
    _channel = _client.channel(
      'room:$roomId',
      opts: RealtimeChannelConfig(self: true),
    );
    _channel.onBroadcast(event: 'signal', callback: _onBroadcast);
    _channel.onPresenceSync(callback: (_) {
      final state = _channel.presenceState();
      _participantCount = state.values.fold<int>(
        0,
        (sum, presences) => sum + presences.length,
      );
      notifyListeners();
    });
  }

  final SupabaseClient _client;
  final String roomId;
  late final RealtimeChannel _channel;

  RoomSocketStatus _status = RoomSocketStatus.disconnected;
  @override
  RoomSocketStatus get status => _status;

  int? _participantCount;
  @override
  int? get participantCount => _participantCount;

  final List<String> _events = [];
  @override
  List<String> get events => List.unmodifiable(_events);

  final StreamController<Map<String, Object?>> _messages =
      StreamController<Map<String, Object?>>.broadcast();
  @override
  Stream<Map<String, Object?>> get messages => _messages.stream;

  static Future<SupabaseRoomSocket> connect(
    SupabaseClient client,
    String roomId, {
    String? pseudo,
  }) async {
    final socket = SupabaseRoomSocket._(client, roomId);
    final completer = Completer<void>();
    socket._channel.subscribe((status, error) {
      if (status == RealtimeSubscribeStatus.subscribed) {
        socket._status = RoomSocketStatus.connected;
        socket.notifyListeners();
        if (!completer.isCompleted) {
          completer.complete();
        }
      } else if (error != null ||
          status == RealtimeSubscribeStatus.channelError ||
          status == RealtimeSubscribeStatus.timedOut) {
        socket._status = RoomSocketStatus.error;
        socket.notifyListeners();
        if (!completer.isCompleted) {
          completer.completeError(
            error ?? Exception('Connexion temps réel refusée'),
          );
        }
      }
    });
    try {
      await completer.future.timeout(const Duration(seconds: 15));
      if (pseudo != null) {
        await socket._channel.track({'pseudo': pseudo});
      }
      return socket;
    } catch (error) {
      socket.dispose();
      rethrow;
    }
  }

  void _onBroadcast(Map<String, dynamic> payload) {
    final message = payload['message'];
    if (message is Map<String, dynamic>) {
      final decoded = Map<String, Object?>.from(message);
      _events.add(jsonEncode(decoded));
      _messages.add(decoded);
      notifyListeners();
    }
  }

  @override
  void sendJson(Map<String, Object?> message) {
    _channel.sendBroadcastMessage(event: 'signal', payload: {'message': message});
  }

  @override
  void dispose() {
    _channel.unsubscribe();
    _messages.close();
    super.dispose();
  }
}
