// Facebook sign-in shows only once Clerk has it on (/environment), like the
// website's prebuilt <SignIn/>.
import 'package:flutter_test/flutter_test.dart';
import 'package:auroraflix/core/auth/auth_controller.dart';

void main() {
  test('reads the enabled social providers from /environment', () {
    final body = {
      'user_settings': {
        'social': {
          'oauth_google': {'enabled': true, 'authenticatable': true},
          'oauth_facebook': {'enabled': true, 'authenticatable': true},
          'oauth_github': {'enabled': false, 'authenticatable': true},
          'oauth_apple': {'enabled': true, 'authenticatable': false},
        },
      },
    };
    expect(socialProvidersFromEnvironment(body), {'google', 'facebook'});
  });

  test('nothing when Facebook is off or the answer is odd', () {
    expect(socialProvidersFromEnvironment({'user_settings': {'social': {'oauth_google': {'enabled': true}}}}), {'google'});
    expect(socialProvidersFromEnvironment(const {}), isEmpty);
    expect(socialProvidersFromEnvironment({'user_settings': {'social': {'oauth_facebook': 'yes'}}}), isEmpty);
  });
}
