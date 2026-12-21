class AppConfig {
  const AppConfig._();

  static const String serverUrl = String.fromEnvironment(
    'SERVER_URL',
    defaultValue: 'ws://localhost:8080',
  );

  static const int localRoomMemberLimit = 10;
  static const int onlineRoomMemberLimit = 50;
}
