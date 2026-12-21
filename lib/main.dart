import 'package:material_ui/material_ui.dart';

import 'config.dart';
import 'screens/home_screen.dart';
import 'services/room_socket_service.dart';

void main() {
  runApp(const MovieRoomApp());
}

class MovieRoomApp extends StatefulWidget {
  const MovieRoomApp({super.key});

  @override
  State<MovieRoomApp> createState() => _MovieRoomAppState();
}

class _MovieRoomAppState extends State<MovieRoomApp> {
  late final RoomSocketService _socketService;

  @override
  void initState() {
    super.initState();
    _socketService = RoomSocketService(serverUrl: AppConfig.serverUrl);
  }

  @override
  void dispose() {
    _socketService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MovieRoom',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: HomeScreen(socketService: _socketService),
    );
  }
}
