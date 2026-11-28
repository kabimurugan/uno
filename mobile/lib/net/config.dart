/// Server URL for Socket.IO.
///
/// Override at build/run time:
/// `flutter run --dart-define=SERVER_URL=http://192.168.1.10:3000`
const String kServerUrl = String.fromEnvironment(
  'SERVER_URL',
  defaultValue: 'http://127.0.0.1:3000',
);
