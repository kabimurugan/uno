/// Server URL for Socket.IO.
///
/// Emulator/default uses loopback. Physical Android devices need the PC LAN IP:
/// `flutter run --dart-define=SERVER_URL=http://192.168.1.14:3000`
/// `flutter build apk --debug --dart-define=SERVER_URL=http://192.168.1.14:3000`
const String kServerUrl = String.fromEnvironment(
  'SERVER_URL',
  defaultValue: 'http://127.0.0.1:3000',
);
