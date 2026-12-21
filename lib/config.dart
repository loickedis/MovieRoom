class AppConfig {
  const AppConfig._();

  static const String serverUrl = String.fromEnvironment(
    'SERVER_URL',
    defaultValue: 'ws://localhost:8080',
  );

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  static const String supabaseKey = String.fromEnvironment('SUPABASE_KEY');

  static const int localRoomMemberLimit = 10;
  static const int onlineRoomMemberLimit = 50;
}
