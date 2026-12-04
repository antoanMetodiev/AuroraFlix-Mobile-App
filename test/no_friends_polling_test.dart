// The friends / notifications data is pushed over the WebSocket only, as on
// the site (my-app lib/no-friends-polling.test.ts). The 5s / 25s / 30s polls
// were removed 2026-12-04; this keeps them from coming back.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _code(String path) => File(path).readAsStringSync().replaceAll(RegExp(r'//.*$', multiLine: true), '');

void main() {
  for (final path in ['lib/core/friends/friends_store.dart', 'lib/screens/friends/notifications_panel.dart']) {
    test('$path has no polling timer', () {
      expect(_code(path).contains('Timer.periodic'), isFalse);
    });
  }

  test('a reconnected socket re-reads once', () {
    final store = _code('lib/core/friends/friends_store.dart');
    expect(store.contains('if (_everOpened && !_closed) onReconnected();'), isTrue);
    expect(store.contains("_friends.add('socket_reconnected')"), isTrue);
  });
}
