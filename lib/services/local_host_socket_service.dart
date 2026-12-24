import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'local_video_server.dart';
import 'room_socket_service.dart';

class LocalHostSocketService extends RoomSocket {
  LocalHostSocketService({required this.roomId, required this.secretCode});

  final String roomId;
  final String secretCode;

  HttpServer? _server;
  String? _lanIp;
  final Map<String, WebSocket> _clients = {};
  int _nextClientId = 1;

  RoomSocketStatus _status = RoomSocketStatus.disconnected;
  @override
  RoomSocketStatus get status => _status;

  @override
  int? get participantCount => _clients.length + 1;

  final List<String> _events = [];
  @override
  List<String> get events => List.unmodifiable(_events);

  final StreamController<Map<String, Object?>> _messages =
      StreamController<Map<String, Object?>>.broadcast();
  @override
  Stream<Map<String, Object?>> get messages => _messages.stream;

  Future<void> start() async {
    if (_server != null) {
      return;
    }
    final server = await HttpServer.bind(InternetAddress.anyIPv4, 0);
    _server = server;
    _lanIp = await LocalVideoServer.findLanIpAddress();
    server.listen((request) async {
      if (WebSocketTransformer.isUpgradeRequest(request)) {
        final socket = await WebSocketTransformer.upgrade(request);
        _onClient(socket);
      } else {
        request.response.statusCode = HttpStatus.badRequest;
        await request.response.close();
      }
    });
    _status = RoomSocketStatus.connected;
    notifyListeners();
  }

  int get port => _server?.port ?? 0;

  String get hostAddress => '${_lanIp ?? '127.0.0.1'}:$port';

  @override
  void sendJson(Map<String, Object?> message) {
    final data = jsonEncode(message);
    for (final client in _clients.values) {
      client.add(data);
    }
    _messages.add(message);
    notifyListeners();
  }

  void _onClient(WebSocket socket) {
    var clientId = '';
    socket.listen((data) {
      if (data is! String) {
        return;
      }
      _events.add(data);
      Map<String, Object?>? message;
      try {
        final decoded = jsonDecode(data);
        if (decoded is Map<String, Object?>) {
          message = decoded;
        }
      } catch (_) {}

      if (message?['type'] == 'join_local') {
        if (message!['room_id'] == roomId && message['code'] == secretCode) {
          clientId = 'client-${_nextClientId++}';
          _clients[clientId] = socket;
          sendJson({
            'type': 'peer_joined',
            'client_id': clientId,
            'pseudo': message['pseudo'],
          });
          sendJson({'type': 'participants', 'count': participantCount});
          notifyListeners();
        } else {
          socket.close(WebSocketStatus.policyViolation, 'Accès refusé');
        }
        return;
      }

      if (clientId.isNotEmpty && message != null) {
        final isComment = message['type'] == 'comment';
        for (final entry in _clients.entries) {
          if (isComment || entry.key != clientId) {
            entry.value.add(data);
          }
        }
        _messages.add(message);
        notifyListeners();
      }
    }, onDone: () {
      if (clientId.isNotEmpty) {
        _clients.remove(clientId);
        if (_status == RoomSocketStatus.connected) {
          sendJson({'type': 'participants', 'count': participantCount});
        }
        notifyListeners();
      }
    });
  }

  Future<void> close() async {
    for (final client in _clients.values) {
      await client.close();
    }
    _clients.clear();
    await _server?.close(force: true);
    _server = null;
    _status = RoomSocketStatus.disconnected;
    notifyListeners();
  }

  @override
  void dispose() {
    close();
    _messages.close();
    super.dispose();
  }
}
