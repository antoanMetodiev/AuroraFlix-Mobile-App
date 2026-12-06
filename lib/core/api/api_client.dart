import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../auth/auth_controller.dart';
import '../config.dart';
import '../i18n/locale.dart';
import 'rate_limit.dart';

/// Thin JSON client for lumo-api-gateway. Like the website's getJson(), a
/// failed request never throws — it yields null and callers fall back to an
/// empty state, so one backend service being down (or cold-starting on
/// Render) can't take a whole screen down with it.
///
/// Every call goes to the primary gateway (Oracle) first and, when that is
/// unreachable, to the backup (Render) — see [shouldFallBack].
class ApiClient {
  ApiClient({
    http.Client? httpClient,
    this.tokenProvider,
    this.language,
    this.baseUrl = apiBaseUrl,
    this.fallbackUrl = apiFallbackUrl,
    this.primaryTimeout = const Duration(seconds: 8),
    this.requestTimeout = const Duration(seconds: 20),
    RateLimitNotice? notice,
  })  : _http = httpClient ?? http.Client(),
        notice = notice ?? rateLimitNotice;

  /// Where a limited call (429 + X-Rate-Limited) is reported.
  final RateLimitNotice notice;

  /// Primary gateway, and the backup used when it fails ("" = none).
  final String baseUrl;
  final String fallbackUrl;

  /// How long a read waits for the primary before trying the backup.
  final Duration primaryTimeout;

  /// The overall limit for one attempt (and for any write).
  final Duration requestTimeout;

  final http.Client _http;

  /// Supplies the Clerk session token for authenticated calls (wired up with
  /// sign-in). Null / returning null means the call goes out anonymous.
  final Future<String?> Function()? tokenProvider;

  /// The UI language (bg / el / es; null for English), sent as ?lang on every
  /// GET — the movies and series services then answer with that language's
  /// titles, descriptions, posters and trailers, like the website.
  final String? language;

  Uri uri(String path, [Map<String, Object?>? params, String? base]) {
    final query = <String, String>{
      for (final entry in (params ?? const {}).entries)
        if (entry.value != null && '${entry.value}'.isNotEmpty) entry.key: '${entry.value}',
    };
    return Uri.parse('${base ?? baseUrl}$path').replace(queryParameters: query.isEmpty ? null : query);
  }

  Future<Map<String, String>> _headers({bool json = false}) async {
    final token = await tokenProvider?.call();
    return {if (json) 'Content-Type': 'application/json', if (token != null) 'Authorization': 'Bearer $token'};
  }

  Future<Object?> getJson(String path, [Map<String, Object?>? params]) async {
    try {
      final localized = language == null ? params : {...?params, 'lang': language};
      final headers = await _headers();
      final response = await _withFallback('GET', (base) => _http.get(uri(path, localized, base), headers: headers));
      _noteRateLimit(response);
      if (response.statusCode < 200 || response.statusCode >= 300) return null;
      return jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      return null;
    }
  }

  Future<http.Response?> send(String method, String path, {Object? body, Map<String, Object?>? params}) async {
    try {
      final headers = await _headers(json: body != null);
      final response = await _withFallback(method, (base) async {
        final request = http.Request(method, uri(path, params, base))..headers.addAll(headers);
        if (body != null) request.body = jsonEncode(body);
        return http.Response.fromStream(await _http.send(request));
      });
      _noteRateLimit(response);
      return response;
    } catch (_) {
      return null;
    }
  }

  /// Runs [attempt] against the primary gateway, then against the backup when
  /// [shouldFallBack] says so, the primary could not be reached at all, or a
  /// read took longer than [primaryTimeout]. A write that timed out is never
  /// repeated: the gateway may already have applied it.
  Future<http.Response> _withFallback(String method, Future<http.Response> Function(String base) attempt) async {
    if (fallbackUrl.isEmpty || fallbackUrl == baseUrl) return attempt(baseUrl).timeout(requestTimeout);
    final idempotent = _isIdempotent(method);
    try {
      final response = await attempt(baseUrl).timeout(idempotent ? primaryTimeout : requestTimeout);
      if (!shouldFallBack(method, response.statusCode)) return response;
    } on TimeoutException {
      if (!idempotent) rethrow;
    } catch (_) {
      // Unreachable (DNS, connection refused, TLS…): never got to the gateway.
    }
    return attempt(fallbackUrl).timeout(requestTimeout);
  }

  /// Over the gateway's per-IP limit: the app-wide notice shows the wait.
  void _noteRateLimit(http.Response response) {
    final seconds = rateLimitSeconds(response);
    if (seconds != null) notice.report(seconds);
  }

  static bool _isIdempotent(String method) => method.toUpperCase() == 'GET' || method.toUpperCase() == 'HEAD';

  /// Cloudflare's own "origin unreachable" answers (tunnel down) mean the
  /// gateway never saw the request, so any method is repeated on the backup;
  /// 502/503/504 come from the gateway itself, so only reads are.
  static bool shouldFallBack(String method, int status) {
    if (const {520, 521, 522, 523, 524, 525, 526, 530}.contains(status)) return true;
    return _isIdempotent(method) && const {502, 503, 504}.contains(status);
  }

  /// A [send] response's JSON body, or null if it isn't JSON.
  static Object? decode(http.Response response) {
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      return null;
    }
  }

  /// The gateway sometimes wraps collections as `{ value: T[], Count: n }`
  /// (OData-style) and sometimes returns a bare array — both are handled.
  static List<Map<String, dynamic>> unwrapList(Object? data) {
    final list = data is List ? data : (data is Map && data['value'] is List ? data['value'] as List : const []);
    return list.whereType<Map<String, dynamic>>().toList();
  }
}

/// Signed in, every gateway call carries the Clerk session token. Watching the
/// language rebuilds the client on a language switch, and with it every
/// provider that loads data through it — so screens reload translated.
final apiClientProvider = Provider<ApiClient>((ref) {
  final locale = ref.watch(localeProvider);
  return ApiClient(tokenProvider: () => ref.read(authProvider.notifier).getToken(), language: locale == AppLocale.en ? null : locale.name);
});
