import 'dart:convert';

import 'package:auroraflix/core/auth/auth_controller.dart';
import 'package:auroraflix/core/auth/clerk_models.dart';
import 'package:auroraflix/core/contact.dart';
import 'package:auroraflix/core/i18n/locale.dart';
import 'package:auroraflix/screens/contact/contact_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The contact screen (website: /contact): validation, what it sends to the
/// site's /api/contact, and the answers it shows. The network is a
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

class _Site {
  _Site({this.code = 200, this.body = '{"ok":true}'});

  int code;
  String body;
  final posts = <http.Request>[];

  late final client = MockClient((request) async {
    if (request.url.path == '/api/contact') {
      posts.add(request);
      return http.Response(body, code);
    }
    return http.Response('{}', 404);
  });
}

Future<void> _pump(WidgetTester tester, _Site site, {bool signedIn = false}) async {
  SharedPreferences.setMockInitialValues({'auroraflix_locale': 'bg'});
  final preferences = await SharedPreferences.getInstance();
  tester.view.physicalSize = const Size(390 * 3, 3000 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await http.runWithClient(
    () => tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          authProvider.overrideWith(signedIn ? _SignedIn.new : _SignedOut.new),
        ],
        child: const MaterialApp(home: Scaffold(body: ContactScreen())),
      ),
    ),
    () => site.client,
  );
  await tester.pump();
}

Finder _field(String hint) => find.widgetWithText(TextField, hint);

Future<void> _send(WidgetTester tester, _Site site) async {
  await http.runWithClient(() => tester.tap(find.text('Изпрати')), () => site.client);
  await http.runWithClient(() => tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50))), () => site.client);
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  group('validateContact', () {
    test('message length and an optional, well-formed e-mail', () {
      expect(validateContact(email: '', message: 'кратко'), 'message_short');
      expect(validateContact(email: '', message: '   Плейърът не тръгва.  '), isNull);
      expect(validateContact(email: '', message: 'x' * (ContactLimits.messageMax + 1)), 'message_long');
      expect(validateContact(email: 'not-an-email', message: 'Плейърът не тръгва.'), 'email_invalid');
      expect(validateContact(email: 'x@y.com>, evil@z.com', message: 'Плейърът не тръгва.'), 'email_invalid');
      expect(validateContact(email: ' ivan@mail.bg ', message: 'Плейърът не тръгва.'), isNull);
    });
  });

  testWidgets('an empty name is shown as "Случаен потребител", a typed one replaces it', (tester) async {
    final site = _Site();
    await _pump(tester, site);
    expect(find.textContaining('„Случаен потребител“', findRichText: true), findsOneWidget);

    await tester.enterText(_field('Как да те наричам?'), 'Мария');
    await tester.pump();
    expect(find.textContaining('„Мария“', findRichText: true), findsOneWidget);
    expect(find.textContaining('Случаен потребител', findRichText: true), findsNothing);
  });

  testWidgets('never says where the message goes', (tester) async {
    await _pump(tester, _Site());
    expect(find.textContaining('@gmail', findRichText: true), findsNothing);
    expect(find.textContaining('вижда го само създателят', findRichText: true), findsOneWidget);
  });

  testWidgets('a too-short message is stopped in the app, nothing is sent', (tester) async {
    final site = _Site();
    await _pump(tester, site);
    await tester.enterText(_field('Какво не работи? На кой филм/сериал и какво се случва?'), 'кратко');
    await _send(tester, site);
    expect(site.posts, isEmpty);
    expect(find.textContaining('Напиши поне 10 знака'), findsOneWidget);
  });

  testWidgets('sends the category, name, e-mail and message with the session token, then thanks', (tester) async {
    final site = _Site();
    await _pump(tester, site, signedIn: true);
    await tester.tap(find.text('Идея'));
    await tester.pump();
    await tester.enterText(_field('Как да те наричам?'), 'Иван');
    await tester.enterText(_field('ime@primer.bg'), 'ivan@mail.bg');
    await tester.enterText(_field('Какво би искал да има в AuroraFlix?'), 'Добавете повече аниме, моля!');
    await _send(tester, site);

    final post = site.posts.single;
    expect(post.headers['Authorization'], 'Bearer token');
    final body = jsonDecode(post.body) as Map<String, dynamic>;
    expect(body, containsPair('category', 'idea'));
    expect(body, containsPair('name', 'Иван'));
    expect(body, containsPair('email', 'ivan@mail.bg'));
    expect(body, containsPair('message', 'Добавете повече аниме, моля!'));
    expect(body, containsPair('website', ''));
    expect(body, containsPair('client', 'app'));
    expect(body['startedAt'], isA<int>());

    expect(find.text('Получих го. Благодаря!'), findsOneWidget);
    expect(find.textContaining('Ще ти отговоря на имейла'), findsOneWidget);

    await tester.tap(find.text('Напиши още едно'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Изпрати'), findsOneWidget);
  });

  testWidgets('signed out: no Authorization header', (tester) async {
    final site = _Site();
    await _pump(tester, site);
    await tester.enterText(_field('Какво не работи? На кой филм/сериал и какво се случва?'), 'Плейърът не тръгва на Дюн.');
    await _send(tester, site);
    expect(site.posts.single.headers.containsKey('Authorization'), isFalse);
    expect(find.textContaining('Ще го прочета'), findsOneWidget);
  });

  testWidgets('shows the site\'s errors: limit and unavailable', (tester) async {
    final site = _Site(code: 429, body: '{"error":"limited","retryAfterS":100}');
    await _pump(tester, site);
    await tester.enterText(_field('Какво не работи? На кой филм/сериал и какво се случва?'), 'Плейърът не тръгва на Дюн.');
    await _send(tester, site);
    expect(find.textContaining('Изпрати много съобщения'), findsOneWidget);

    site
      ..code = 503
      ..body = 'Error 1102';
    await _send(tester, site);
    expect(find.textContaining('В момента не мога да получа'), findsOneWidget);
    expect(find.text('Получих го. Благодаря!'), findsNothing);
  });
}
