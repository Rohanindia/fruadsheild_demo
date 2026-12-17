/// Whether the running app shows offline sample data (demo) or the signed-in
/// user's real records from the backend. Set once by `FraudShieldApp`.
///
/// Defaults to demo so widgets built on their own (e.g. in widget tests) keep
/// their sample-data labels.
class AppMode {
  AppMode._();

  static bool isDemo = true;

  /// Returns [demo] text in demo mode and [live] text with the backend.
  static String pick(String demo, String live) => isDemo ? demo : live;
}
