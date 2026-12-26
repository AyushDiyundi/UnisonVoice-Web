/// Compile-time demo switch for the clickable team demo (separate showcase
/// site). A normal build (no dart-define) has every demo hook inert.
const bool kDemoMode = bool.fromEnvironment('DEMO_MODE');

/// What a `/talk?demo=…` query parameter does in the current build.
class DemoTalkOptions {
  const DemoTalkOptions({this.simulateError = false, this.forceOffline = false});

  final bool simulateError;
  final bool forceOffline;
}

/// Pure so the gate itself is unit-testable: a normal build must ignore the
/// parameter entirely; only DEMO_MODE builds react to it.
DemoTalkOptions resolveDemoTalkOptions({required bool demoMode, String? demo}) {
  if (!demoMode) return const DemoTalkOptions();
  return DemoTalkOptions(
    simulateError: demo == 'error',
    forceOffline: demo == 'offline',
  );
}
