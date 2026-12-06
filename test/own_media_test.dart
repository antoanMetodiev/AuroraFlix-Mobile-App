import 'dart:io';

import 'package:auroraflix/core/bg_audio.dart';
import 'package:auroraflix/screens/details/player_telemetry.dart';
import 'package:flutter_test/flutter_test.dart';

// Our own licensed copies (website: lib/self-hosted-media.ts), player 9.
void main() {
  test('ownPlayerUrl opens bg-player.html with the file in the fragment', () {
    const file = 'https://storage.blomp.com/b/movies-514847-The.Hunt.mkv?X-Amz-Signature=abc&X-Amz-Expires=21600';
    final uri = Uri.parse(ownPlayerUrl(file, subtitleUrl: 'https://x/api/subtitles/514847', title: 'Ловът', startAt: 90));
    expect(uri.path, '/bg-player.html');
    expect(uri.query, isEmpty, reason: 'the signed link must not reach our server');
    final fragment = Uri.splitQueryString(uri.fragment);
    expect(fragment['file'], file);
    expect(fragment['sub'], 'https://x/api/subtitles/514847');
    expect(fragment['title'], 'Ловът');
    expect(fragment['start'], '90');
    expect(Uri.splitQueryString(Uri.parse(ownPlayerUrl(file)).fragment).containsKey('sub'), isFalse);
  });

  test('its real position is read for continue watching', () {
    final update = extractProgress(9, 'https://auroraflix.cloud', {'type': 'BG_AUDIO_PROGRESS', 'currentTime': 61.5, 'duration': 5400});
    expect(update?.currentTime, 61.5);
    expect(update?.duration, 5400);
    expect(extractProgress(9, 'https://auroraflix.cloud', {'type': 'OTHER'}), isNull);
  });

  test('player 1 when there is a copy, before the other БГ аудио players', () {
    final source = File('lib/screens/details/player_section.dart').readAsStringSync();
    expect(source, contains('final order = [if (ownFile != null) _ownMediaPlayer, if (bgAudioMaster != null) _bgAudioPlayer'));
    expect(source, contains('if (file != null && !_hasStarted && !_userChangedPlayer) _active = _ownMediaPlayer;'));
    expect(source, contains("if (_active == _ownMediaPlayer && data is Map && data['type'] == 'BG_AUDIO_FAILED')"));
  });
}
