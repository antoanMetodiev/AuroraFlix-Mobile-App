import 'dart:convert';

import 'package:http/http.dart' as http;

import 'config.dart';

/// The contact form (website: lib/contact.ts + app/api/contact): the app
/// posts to the site's /api/contact, which e-mails the creator. Where it goes
/// is a server secret — the app never knows the address.

enum ContactCategory { broken, complaint, idea, other }

abstract final class ContactLimits {
  static const name = 60;
  static const email = 120;
  static const messageMin = 10;
  static const messageMax = 4000;
}

/// What the site answered, or why it didn't: the same error codes as the site.
sealed class ContactResult {
  const ContactResult();
}

class ContactSent extends ContactResult {
  const ContactSent();
}

class ContactFailed extends ContactResult {
  const ContactFailed(this.error);

  /// message_short | message_long | name_long | email_invalid |
  /// category_invalid | bad_request | limited | unavailable | network
  final String error;
}

const contactErrors = {
  'message_short', 'message_long', 'name_long', 'email_invalid', 'category_invalid', 'bad_request', 'limited', 'unavailable', 'network', //
};

/// The site's own checks, done before sending so the answer is instant.
String? validateContact({required String email, required String message}) {
  if (message.trim().length < ContactLimits.messageMin) return 'message_short';
  if (message.trim().length > ContactLimits.messageMax) return 'message_long';
  final e = email.trim();
  if (e.isNotEmpty && (e.length > ContactLimits.email || !RegExp(r'^[^\s@<>()",;:]+@[^\s@<>()",;:]+\.[^\s@<>()",;:]{2,}$').hasMatch(e))) {
    return 'email_invalid';
  }
  return null;
}

Future<ContactResult> sendContact({
  required ContactCategory category,
  required String name,
  required String email,
  required String message,
  required int startedAt,
  required String locale,
  String? token,
}) async {
  final http.Response response;
  try {
    response = await http
        .post(
          Uri.parse('$siteUrl/api/contact'),
          headers: {'Content-Type': 'application/json', 'Authorization': ?(token == null ? null : 'Bearer $token')},
          body: jsonEncode({
            'name': name,
            'email': email,
            'category': category.name,
            'message': message,
            'website': '',
            'startedAt': startedAt,
            'locale': locale,
            'client': 'app',
          }),
        )
        .timeout(const Duration(seconds: 30));
  } catch (_) {
    return const ContactFailed('network');
  }
  Object? data;
  try {
    data = jsonDecode(response.body);
  } catch (_) {}
  if (response.statusCode == 200 && data is Map && data['ok'] == true) return const ContactSent();
  final error = data is Map ? data['error'] : null;
  if (error is String && contactErrors.contains(error)) return ContactFailed(error);
  return ContactFailed(response.statusCode == 429 ? 'limited' : 'unavailable');
}
