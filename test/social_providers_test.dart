// Social sign-in buttons show only once Clerk has the provider on
// (/environment), in Clerk's order and layout, like the website's prebuilt
// <SignIn/>.
import 'package:auroraflix/core/auth/auth_controller.dart';
import 'package:auroraflix/screens/auth/clerk_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads the enabled social providers from /environment', () {
    final body = {
      'user_settings': {
        'social': {
          'oauth_google': {'enabled': true, 'authenticatable': true},
          'oauth_facebook': {'enabled': true, 'authenticatable': true},
          'oauth_microsoft': {'enabled': true, 'authenticatable': true},
          'oauth_github': {'enabled': false, 'authenticatable': true},
          'oauth_apple': {'enabled': true, 'authenticatable': false},
        },
      },
    };
    expect(socialProvidersFromEnvironment(body), {'google', 'facebook', 'microsoft'});
  });

  test('nothing when a provider is off or the answer is odd', () {
    expect(socialProvidersFromEnvironment({'user_settings': {'social': {'oauth_google': {'enabled': true}}}}), {'google'});
    expect(socialProvidersFromEnvironment(const {}), isEmpty);
    expect(socialProvidersFromEnvironment({'user_settings': {'social': {'oauth_facebook': 'yes'}}}), isEmpty);
  });

  test('hidden Facebook (authenticatable off) leaves Google + Microsoft', () {
    final body = {
      'user_settings': {
        'social': {
          'oauth_google': {'enabled': true, 'authenticatable': true},
          'oauth_facebook': {'enabled': true, 'authenticatable': false},
          'oauth_microsoft': {'enabled': true, 'authenticatable': true},
        },
      },
    };
    expect(socialButtonOrder(socialProvidersFromEnvironment(body)), ['google', 'microsoft']);
  });

  test('buttons follow Clerk order (alphabetical), Google alone on error', () {
    expect(socialButtonOrder({'microsoft', 'google', 'facebook'}), ['facebook', 'google', 'microsoft']);
    expect(socialButtonOrder({'microsoft', 'google'}), ['google', 'microsoft']);
    expect(socialButtonOrder(const {}), ['google']);
  });

  Future<void> pump(WidgetTester tester, List<String> providers, {void Function(String)? onPressed, String? busy}) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 360,
            child: ClerkSocialButtons(providers: providers, busy: busy, onPressed: onPressed ?? (_) {}),
          ),
        ),
      ),
    );
  }

  testWidgets('fewer than 3: full-width "Continue with X" buttons', (tester) async {
    final pressed = <String>[];
    await pump(tester, ['google', 'microsoft'], onPressed: pressed.add);

    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Continue with Microsoft'), findsOneWidget);
    await tester.tap(find.text('Continue with Microsoft'));
    expect(pressed, ['microsoft']);
  });

  testWidgets('3 or more: one row of logo-only buttons', (tester) async {
    final pressed = <String>[];
    await pump(tester, ['facebook', 'google', 'microsoft'], onPressed: pressed.add);

    expect(find.textContaining('Continue with'), findsNothing);
    expect(find.bySemanticsLabel('Continue with Microsoft'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Continue with Facebook'));
    expect(pressed, ['facebook']);
  });

  testWidgets('providers without a logo are left out', (tester) async {
    await pump(tester, ['github', 'google']);

    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.textContaining('GitHub'), findsNothing);
  });

  testWidgets('a running sign-in shows a spinner and ignores taps', (tester) async {
    final pressed = <String>[];
    await pump(tester, ['google', 'microsoft'], onPressed: pressed.add, busy: 'microsoft');

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.text('Continue with Microsoft'));
    expect(pressed, isEmpty);
  });
}
