import 'dart:io';
import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';
import '../models/online_room.dart';
import 'supabase_room_socket.dart';

class SupabaseService {
  SupabaseService._(this._client);

  static bool _initialized = false;

  final SupabaseClient _client;
  SupabaseClient get client => _client;

  static Future<SupabaseService> init() async {
    if (AppConfig.supabaseUrl.isEmpty || AppConfig.supabaseKey.isEmpty) {
      throw Exception(
        'Configuration Supabase manquante : SUPABASE_URL et SUPABASE_KEY',
      );
    }
    if (!_initialized) {
      await Supabase.initialize(
        url: AppConfig.supabaseUrl,
        publishableKey: AppConfig.supabaseKey,
      );
      _initialized = true;
    }
    return SupabaseService._(Supabase.instance.client);
  }

  Future<OnlineRoom> createRoom(String pseudo) async {
    final room = OnlineRoom(id: _randomCode(8), secretCode: _randomCode(6));
    await _client.from('rooms').insert({
      'id': room.id,
      'code': room.secretCode,
      'host_pseudo': pseudo,
    });
    return room;
  }

  Future<OnlineRoom> joinRoom(String id, String code) async {
    try {
      await _client
          .from('rooms')
          .select()
          .eq('id', id.toUpperCase())
          .eq('code', code.toUpperCase())
          .single();
    } catch (_) {
      throw Exception('Salon introuvable ou code invalide');
    }
    return OnlineRoom(id: id.toUpperCase(), secretCode: code.toUpperCase());
  }

  Future<String> uploadVideo(String roomId, String filePath) async {
    final file = File(filePath);
    final fileName =
        '${DateTime.now().millisecondsSinceEpoch}_${file.uri.pathSegments.last}';
    final path = '$roomId/$fileName';
    await _client.storage.from('videos').upload(
      path,
      file,
      fileOptions: const FileOptions(contentType: 'video/mp4'),
    );
    return _client.storage.from('videos').getPublicUrl(path);
  }

  Future<SupabaseRoomSocket> connectRoom(String roomId) =>
      SupabaseRoomSocket.connect(_client, roomId);

  static String _randomCode(int length) {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random.secure();
    return String.fromCharCodes(
      List.generate(
        length,
        (_) => alphabet.codeUnitAt(random.nextInt(alphabet.length)),
      ),
    );
  }
}
