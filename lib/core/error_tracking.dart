import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:sentry/sentry.dart';

/// Sentry project DSN for the app (not a secret — it only lets the app send
/// events). --dart-define=SENTRY_DSN= (empty) turns it off; debug builds never report.
const sentryDsn = String.fromEnvironment(
  'SENTRY_DSN',
  defaultValue: 'https://738e57544a8052ca170b0e5b2d145a3f@o4512533280129024.ingest.de.sentry.io/4512533289369680',
);

/// Crash and error reporting (Sentry). The pure-Dart SDK on purpose — no
/// native plugin code, so it ships in a Shorebird patch:
///  - Flutter framework errors (build/layout/paint) → FlutterError.onError;
///  - uncaught async errors → PlatformDispatcher.onError;
///  - [reportError] for caught failures worth knowing about.
/// Each event carries the app version, the platform and whether it's a TV.
Future<void> initErrorTracking({required bool isTv}) async {
  if (sentryDsn.isEmpty || kDebugMode) return;
  String release = 'auroraflix-mobile';
  try {
    final info = await PackageInfo.fromPlatform();
    release = 'auroraflix-mobile@${info.version}+${info.buildNumber}';
  } catch (_) {}

  await Sentry.init((options) {
    options.dsn = sentryDsn;
    options.environment = 'production';
    options.release = release;
    options.sendDefaultPii = false;
    options.attachStacktrace = true;
    options.tracesSampleRate = 0;
  });
  await Sentry.configureScope((scope) async {
    await scope.setTag('platform', kIsWeb ? 'web' : defaultTargetPlatform.name);
    await scope.setTag('tv', isTv.toString());
  });

  final previousFlutterError = FlutterError.onError;
  FlutterError.onError = (details) {
    previousFlutterError?.call(details);
    // Images that fail to load are the network's fault, not a bug.
    if (details.library == 'image resource service') return;
    Sentry.captureException(details.exception, stackTrace: details.stack, hint: Hint.withMap({'library': details.library ?? ''}));
  };

  final previousPlatformError = PlatformDispatcher.instance.onError;
  PlatformDispatcher.instance.onError = (error, stack) {
    Sentry.captureException(error, stackTrace: stack);
    return previousPlatformError?.call(error, stack) ?? true;
  };
}

/// Reports a caught failure; [what] names the operation ("load player").
void reportError(String what, Object error, [StackTrace? stack]) {
  if (!Sentry.isEnabled) return;
  Sentry.captureException(error, stackTrace: stack, withScope: (scope) => scope.setTag('operation', what));
}
