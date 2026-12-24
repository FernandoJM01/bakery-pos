/// Whether the server answered lately, as the sync worker last saw it.
///
/// A PIN sign-in (M31) uses it not to keep the cashier waiting for a server
/// the till already knows is out of reach: it checks the PIN on the tablet
/// almost at once, and the server's answer, if it comes, is taken after.
class ServerReachability {
  ServerReachability._();

  static DateTime? lastSuccessAt;
  static DateTime? lastFailureAt;

  /// How long a failed cycle is taken as "out of reach" without a newer one.
  static const window = Duration(minutes: 3);

  static void reached(DateTime at) => lastSuccessAt = at;
  static void missed(DateTime at) => lastFailureAt = at;

  static bool recentlyUnreachable(DateTime now) {
    final failed = lastFailureAt;
    if (failed == null || now.difference(failed) > window) return false;
    final ok = lastSuccessAt;
    return ok == null || failed.isAfter(ok);
  }

  /// For tests.
  static void reset() {
    lastSuccessAt = null;
    lastFailureAt = null;
  }
}
