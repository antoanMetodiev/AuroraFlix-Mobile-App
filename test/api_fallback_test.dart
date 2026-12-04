// ApiClient: Oracle first, Render on failure — the same rules as the
// website's lib/gateway-fetch.ts. The HTTP client is faked.
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:auroraflix/core/api/api_client.dart';

const primary = 'https://origin.example';
const fallback = 'https://backup.example';

/// Answers each call with the next step: a status code, 'down' (connection
/// error) or 'hang' (never answers).
({ApiClient client, List<http.Request> calls}) fake(List<Object> steps, {Duration primaryTimeout = const Duration(seconds: 1)}) {
  final calls = <http.Request>[];
  final mock = MockClient((request) async {
    calls.add(request);
    final step = calls.length <= steps.length ? steps[calls.length - 1] : 200;
    if (step == 'down') throw const SocketException('connection refused');
    if (step == 'hang') return Completer<http.Response>().future;
    final from = request.url.toString().startsWith(fallback) ? 'fallback' : 'primary';
    return http.Response('{"from":"$from"}', step as int);
  });
  return (client: ApiClient(httpClient: mock, baseUrl: primary, fallbackUrl: fallback, primaryTimeout: primaryTimeout), calls: calls);
}

void main() {
  test('uses only the primary when it answers', () async {
    final f = fake([200]);
    expect(await f.client.getJson('/discover-movies'), {'from': 'primary'});
    expect(f.calls, hasLength(1));
  });

  test('falls back with the same path and query when the primary is down', () async {
    final f = fake(['down', 200]);
    expect(await f.client.getJson('/get-series-details', {'id': 1}), {'from': 'fallback'});
    expect(f.calls[1].url.toString(), '$fallback/get-series-details?id=1');
  });

  test('writes are repeated on connection errors and tunnel errors, with the same body', () async {
    for (final step in <Object>['down', 530, 522]) {
      final f = fake([step, 201]);
      final res = await f.client.send('POST', '/comments', body: {'a': 1});
      expect(res?.statusCode, 201, reason: '$step');
      expect(f.calls[1].url.toString(), '$fallback/comments');
      expect(f.calls[1].body, '{"a":1}');
    }
  });

  test('502/503/504 fall back for reads but never for writes', () async {
    for (final status in [502, 503, 504]) {
      final read = fake([status, 200]);
      expect(await read.client.getJson('/get-trending-movies'), {'from': 'fallback'});

      final write = fake([status, 200]);
      expect((await write.client.send('POST', '/search-movies'))?.statusCode, status);
      expect(write.calls, hasLength(1));
    }
  });

  test('real answers (401, 404, 500) are returned as they are', () async {
    for (final status in [401, 404, 500]) {
      final f = fake([status]);
      expect((await f.client.send('GET', '/watchlist'))?.statusCode, status);
      expect(f.calls, hasLength(1));
    }
  });

  test('a read that hangs past the primary timeout goes to the backup', () async {
    final f = fake(['hang', 200], primaryTimeout: const Duration(milliseconds: 50));
    expect(await f.client.getJson('/discover-series'), {'from': 'fallback'});
  });

  test('a write that times out is not repeated', () async {
    final calls = <http.Request>[];
    final client = ApiClient(
      httpClient: MockClient((request) {
        calls.add(request);
        return Completer<http.Response>().future;
      }),
      baseUrl: primary,
      fallbackUrl: fallback,
      primaryTimeout: const Duration(milliseconds: 20),
      requestTimeout: const Duration(milliseconds: 80),
    );
    expect(await client.send('POST', '/playlists'), isNull);
    expect(calls, hasLength(1));
  });

  test('no fallback configured: one attempt only', () async {
    final calls = <http.Request>[];
    final client = ApiClient(
      httpClient: MockClient((request) async {
        calls.add(request);
        throw const SocketException('down');
      }),
      baseUrl: primary,
      fallbackUrl: '',
    );
    expect(await client.getJson('/x'), isNull);
    expect(calls, hasLength(1));
  });

  test('shouldFallBack', () {
    expect(ApiClient.shouldFallBack('GET', 502), isTrue);
    expect(ApiClient.shouldFallBack('POST', 502), isFalse);
    expect(ApiClient.shouldFallBack('DELETE', 530), isTrue);
    expect(ApiClient.shouldFallBack('GET', 500), isFalse);
  });
}
