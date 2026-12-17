/// Build-time configuration, set with `--dart-define`.
///
/// ```
/// flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080     # Android emulator
/// flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8080  # real phone on same Wi-Fi
/// flutter run --dart-define=DEMO_MODE=true                          # offline demo, sample data
/// ```
class AppConfig {
  AppConfig._();

  /// Spring Boot backend base URL. `10.0.2.2` is the host machine as seen
  /// from the Android emulator.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );

  /// When true the app uses local sample data and demo rules, with no backend.
  static const bool demoMode = bool.fromEnvironment('DEMO_MODE');

  /// Upper bound for one HTTP request, including the ML prediction.
  static const Duration requestTimeout = Duration(seconds: 15);
}
