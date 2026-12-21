class AppConfig {
  const AppConfig._();

  static const String serverUrl = String.fromEnvironment(
    'SERVER_URL',
    defaultValue: 'ws://localhost:8080',
  );

  static const String apiBaseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://localhost:3000',
  );

  static const int localRoomMemberLimit = 10;
  static const int onlineRoomMemberLimit = 50;
}
