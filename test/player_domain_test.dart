import 'package:auroraflix/screens/details/player_telemetry.dart';
import 'package:auroraflix/screens/details/player_urls.dart';
import 'package:flutter_test/flutter_test.dart';

// Player 1 = VidSrc on its main domain vidsrc.sh (vidsrc2.ru until
// 2026-12-06) — the site's lib/player-domain.test.ts.
void main() {
  test('the stored vidsrc.icu URL becomes vidsrc.sh with Bulgarian preselected', () {
    final url = Uri.parse(vidsrcUrl('https://vidsrc.icu/embed/movie/1267217', startAt: 300));
    expect(url.host, 'vidsrc.sh');
    expect(url.path, '/embed/movie/1267217');
    expect(url.queryParameters['ds_lang'], 'bg');
    expect(url.queryParameters['startAt'], '300');
  });

  test('progress is read from vidsrc.sh, not from the old mirror', () {
    const event = {'type': 'PLAYER_EVENT', 'data': {'player_status': 'playing', 'player_progress': 12, 'player_duration': 100}};
    expect(extractProgress(1, 'https://vidsrc.sh', event)?.currentTime, 12);
    expect(extractProgress(1, 'https://vidsrc2.ru', event), isNull);
  });
}
