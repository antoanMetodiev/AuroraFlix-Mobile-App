import 'dart:convert';

import 'package:auroraflix/core/auth/auth_controller.dart';
import 'package:auroraflix/core/auth/clerk_models.dart';
import 'package:auroraflix/core/i18n/locale.dart';
import 'package:auroraflix/screens/details/player_urls.dart';
import 'package:auroraflix/screens/details/subtitle_request.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The "Add subtitles" card (SubtitleRequestCard): what it shows and what it
/// sends to the website's /api/subtitles/request. The network is a
/// MockClient — nothing leaves the machine.

class _SignedIn extends AuthController {
  @override
  AuthState build() => const AuthState.signedIn(ClerkSession(id: 's', status: 'active', user: ClerkUser(id: 'u')));

  @override
  Future<String?> getToken() async => 'token';
}

class _SignedOut extends AuthController {
  @override
  AuthState build() => const AuthState.signedOut();
}

/// One fake website: GET answers [status], POST answers [postStatus] /
/// [postCode]. Every request is recorded.
class _Site {
  _Site({this.status, this.postStatus = 'searching', this.postCode = 200});

  String? status;
  String postStatus;
  int postCode;
  final requests = <http.Request>[];

  late final client = MockClient((request) async {
    requests.add(request);
    if (request.url.path != '/api/subtitles/request') return http.Response('not found', 404);
    if (request.method == 'POST') return http.Response(jsonEncode({'status': postStatus}), postCode);
    return http.Response(jsonEncode({'status': status}), 200);
  });

  /// Only the calls to the subtitle-request route (the app also asks /api/geo for the language).
  Iterable<http.Request> get ours => requests.where((r) => r.url.path == '/api/subtitles/request');
  Iterable<http.Request> get posts => ours.where((r) => r.method == 'POST');
}

Future<void> _pump(
  WidgetTester tester,
  _Site site, {
  VidsrcRef target = const MovieRef('550'),
  bool signedIn = true,
  VoidCallback? onReady,
}) async {
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  await http.runWithClient(
    () => tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          authProvider.overrideWith(signedIn ? _SignedIn.new : _SignedOut.new),
        ],
        child: MaterialApp(
          home: Scaffold(body: SubtitleRequestCard(target: target, onReady: onReady ?? () {})),
        ),
      ),
    ),
    () => site.client,
  );
}

/// Lets the card's requests (and their setState) finish.
Future<void> _settle(WidgetTester tester, _Site site, [Duration by = const Duration(milliseconds: 50)]) =>
    http.runWithClient(() => tester.runAsync(() => Future<void>.delayed(by)).then((_) => tester.pump()), () => site.client);

String _t(WidgetTester tester, String key) {
  final container = ProviderScope.containerOf(tester.element(find.byType(SubtitleRequestCard)));
  return container.read(translatorProvider)(key);
}

/// Disposes the card so its poll timer doesn't outlive the test.
Future<void> _unmount(WidgetTester tester) => tester.pumpWidget(const SizedBox());

void main() {
  testWidgets('nobody asked yet: shows the button, and asks for nothing by itself', (tester) async {
    final site = _Site();
    await _pump(tester, site);
    await _settle(tester, site);

    expect(find.text(_t(tester, 'subRequest.title')), findsOneWidget);
    expect(find.text(_t(tester, 'subRequest.button')), findsOneWidget);
    expect(site.ours.single.method, 'GET');
    expect(site.ours.single.url.queryParameters, {'type': 'movie', 'tmdbId': '550'});
    await _unmount(tester);
  });

  testWidgets('tapping files the request with the session token, then follows it to done', (tester) async {
    final site = _Site();
    var ready = 0;
    await _pump(tester, site, onReady: () => ready++);
    await _settle(tester, site);

    await http.runWithClient(() => tester.tap(find.text(_t(tester, 'subRequest.button'))), () => site.client);
    await _settle(tester, site);

    final post = site.posts.single;
    expect(post.headers['Authorization'], 'Bearer token');
    expect(jsonDecode(post.body), {'type': 'movie', 'tmdbId': '550'});
    expect(find.text(_t(tester, 'subRequest.searching')), findsOneWidget);
    expect(find.text(_t(tester, 'subRequest.button')), findsNothing, reason: 'no second request while one is open');

    // OpenSubtitles had it: the next look (5 s later) sees it done.
    site.status = 'done';
    await tester.pump(const Duration(seconds: 6));
    await _settle(tester, site);
    expect(find.text(_t(tester, 'subRequest.done')), findsOneWidget);
    expect(ready, 1, reason: 'the player is told to load the subtitle');
    await _unmount(tester);
  });

  testWidgets('a request already filed by someone shows its state, no button', (tester) async {
    final site = _Site(status: 'queued');
    await _pump(tester, site);
    await _settle(tester, site);

    expect(find.text(_t(tester, 'subRequest.queued')), findsOneWidget);
    expect(find.text(_t(tester, 'subRequest.button')), findsNothing);
    await _unmount(tester);
  });

  testWidgets('an episode sends its season and episode', (tester) async {
    final site = _Site();
    await _pump(tester, site, target: const TvRef('1399', '2', '5'));
    await _settle(tester, site);
    expect(site.ours.first.url.queryParameters, {'type': 'series', 'tmdbId': '1399', 'season': '2', 'episode': '5'});

    await http.runWithClient(() => tester.tap(find.text(_t(tester, 'subRequest.button'))), () => site.client);
    await _settle(tester, site);
    expect(jsonDecode(site.posts.single.body), {'type': 'series', 'tmdbId': '1399', 'season': '2', 'episode': '5'});
    await _unmount(tester);
  });

  testWidgets('the daily limit is shown', (tester) async {
    final site = _Site(postStatus: 'limited', postCode: 429);
    await _pump(tester, site);
    await _settle(tester, site);
    await http.runWithClient(() => tester.tap(find.text(_t(tester, 'subRequest.button'))), () => site.client);
    await _settle(tester, site);

    expect(find.text(_t(tester, 'subRequest.limited')), findsOneWidget);
    expect(find.text(_t(tester, 'subRequest.button')), findsNothing);
    await _unmount(tester);
  });

  testWidgets('a failed request can be tried again', (tester) async {
    final site = _Site(postStatus: 'x', postCode: 502);
    await _pump(tester, site);
    await _settle(tester, site);
    await http.runWithClient(() => tester.tap(find.text(_t(tester, 'subRequest.button'))), () => site.client);
    await _settle(tester, site);

    expect(find.text(_t(tester, 'subRequest.error')), findsOneWidget);
    expect(find.text(_t(tester, 'subRequest.button')), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('signed out: the button leads to sign-in and files nothing', (tester) async {
    final site = _Site();
    await _pump(tester, site, signedIn: false);
    await _settle(tester, site);

    expect(find.text(_t(tester, 'subRequest.signIn')), findsOneWidget);
    expect(find.text(_t(tester, 'subRequest.button')), findsNothing);
    expect(site.posts, isEmpty);
    await _unmount(tester);
  });
}
