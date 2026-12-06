import 'dart:convert';

import 'package:auroraflix/core/api/api_client.dart';
import 'package:auroraflix/core/api/rate_limit.dart';
import 'package:auroraflix/core/i18n/locale.dart';
import 'package:auroraflix/widgets/rate_limit_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// The gateway's 429, exactly as lumo-api-gateway internal/ratelimit writes it.
http.Response limited([String retryAfter = '42']) => http.Response(
      jsonEncode({'error': 'rate_limited', 'retryAfter': int.tryParse(retryAfter) ?? 60}),
      429,
      headers: {'x-rate-limited': '1', 'retry-after': retryAfter, 'content-type': 'application/json'},
    );

void main() {
  group('rateLimitSeconds', () {
    test('reads the wait from the limiter\'s 429', () {
      expect(rateLimitSeconds(limited('42')), 42);
    });

    test('ignores other answers and other 429s', () {
      expect(rateLimitSeconds(http.Response('ok', 200)), isNull);
      // e.g. the daily subtitle-request limit: a 429 without our header.
      expect(rateLimitSeconds(http.Response('{}', 429, headers: {'retry-after': '5'})), isNull);
      expect(rateLimitSeconds(http.Response('{}', 500, headers: {'x-rate-limited': '1'})), isNull);
    });

    test('falls back to a minute when Retry-After is missing or junk', () {
      expect(rateLimitSeconds(limited('soon')), 60);
    });
  });

  group('RateLimitNotice', () {
    test('counts down and only ever pushes the end out', () {
      var now = DateTime(2026, 12, 6, 12);
      final notice = RateLimitNotice(now: () => now);
      expect(notice.secondsLeft(), 0);
      notice.report(30);
      expect(notice.secondsLeft(), 30);
      notice.report(10); // shorter: ignored
      expect(notice.secondsLeft(), 30);
      now = now.add(const Duration(milliseconds: 29500));
      expect(notice.secondsLeft(), 1);
      now = now.add(const Duration(seconds: 1));
      expect(notice.secondsLeft(), 0);
      notice.dismiss();
      expect(notice.value, isNull);
    });
  });

  group('ApiClient reports the limit', () {
    ApiClient client(http.Response Function(http.Request) answer, RateLimitNotice notice) => ApiClient(
          httpClient: MockClient((request) async => answer(request)),
          baseUrl: 'https://origin.test',
          fallbackUrl: '',
          notice: notice,
        );

    test('on writes, and the caller still gets the 429', () async {
      final notice = RateLimitNotice();
      final response = await client((_) => limited('60'), notice).send('POST', '/search-movies', body: {'recordName': 'x'});
      expect(response?.statusCode, 429);
      expect(notice.value, isNotNull);
      expect(notice.secondsLeft(), inInclusiveRange(59, 60));
    });

    test('on reads', () async {
      final notice = RateLimitNotice();
      expect(await client((_) => limited('10'), notice).getJson('/get-movie-details'), isNull);
      expect(notice.secondsLeft(), inInclusiveRange(9, 10));
    });

    test('not on normal answers', () async {
      final notice = RateLimitNotice();
      await client((_) => http.Response('[]', 200), notice).getJson('/x');
      await client((_) => http.Response('{}', 429), notice).send('POST', '/x');
      expect(notice.value, isNull);
    });
  });

  testWidgets('RateLimitToast explains the whole connection is counted and counts down', (tester) async {
    var now = DateTime(2026, 12, 6, 12);
    final notice = RateLimitNotice(now: () => now);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [translatorProvider.overrideWithValue(const Translator(AppLocale.bg))],
        child: MaterialApp(home: Scaffold(body: Center(child: RateLimitToast(notice: notice)))),
      ),
    );
    expect(find.text('Твърде много заявки'), findsNothing);

    notice.report(3);
    await tester.pump();
    expect(find.text('Твърде много заявки'), findsOneWidget);
    expect(find.textContaining('Броим заявките за цялата интернет връзка'), findsOneWidget);
    expect(find.text('Опитай пак след 3 сек.'), findsOneWidget);

    now = now.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Опитай пак след 2 сек.'), findsOneWidget);

    now = now.add(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('Твърде много заявки'), findsNothing);
  });

  testWidgets('RateLimitToast closes on the X', (tester) async {
    final notice = RateLimitNotice();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [translatorProvider.overrideWithValue(const Translator(AppLocale.bg))],
        child: MaterialApp(home: Scaffold(body: Center(child: RateLimitToast(notice: notice)))),
      ),
    );
    notice.report(60);
    await tester.pump();
    await tester.tap(find.byIcon(LucideIcons.x));
    await tester.pump();
    expect(find.text('Твърде много заявки'), findsNothing);
    expect(notice.value, isNull);
  });
}
