import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// The gateway's per-IP limit (lumo-api-gateway internal/ratelimit), the same
/// one the website's Worker applies to its own /api/*: a limited call comes
/// back as 429 with `X-Rate-Limited: 1` and `Retry-After: <seconds>`.
///
/// [ApiClient] reports every such answer to [rateLimitNotice], and
/// RateLimitToast shows one notice with a live countdown, like the site.

/// Seconds to wait when [response] is the limiter's 429, else null.
int? rateLimitSeconds(http.BaseResponse response) {
  if (response.statusCode != 429 || response.headers['x-rate-limited'] != '1') return null;
  final seconds = int.tryParse(response.headers['retry-after'] ?? '');
  return seconds != null && seconds > 0 ? seconds : 60;
}

/// Until when the notice shows (null = hidden).
class RateLimitNotice extends ValueNotifier<DateTime?> {
  RateLimitNotice({DateTime Function()? now})
      : _now = now ?? DateTime.now,
        super(null);

  final DateTime Function() _now;

  /// A later limit only ever pushes the end out, never pulls it in.
  void report(int seconds) {
    final end = _now().add(Duration(seconds: seconds));
    final current = value;
    if (current == null || end.isAfter(current)) value = end;
  }

  /// Seconds left (at least 1 while shown), or 0 when hidden or over.
  int secondsLeft() {
    final end = value;
    if (end == null) return 0;
    final ms = end.difference(_now()).inMilliseconds;
    return ms <= 0 ? 0 : (ms / 1000).ceil();
  }

  void dismiss() => value = null;
}

/// The one app-wide notice.
final rateLimitNotice = RateLimitNotice();
