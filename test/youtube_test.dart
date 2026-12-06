import 'package:auroraflix/core/youtube.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('youtubeId', () {
    test('reads every link shape (same as my-app lib/youtube.ts)', () {
      for (final url in [
        'https://www.youtube.com/watch?v=2ZW9QDB_PHA',
        'https://youtube.com/watch?v=2ZW9QDB_PHA&t=10s',
        'https://m.youtube.com/watch?v=2ZW9QDB_PHA',
        'https://youtu.be/2ZW9QDB_PHA',
        'https://www.youtube.com/embed/2ZW9QDB_PHA',
        'https://www.youtube-nocookie.com/embed/2ZW9QDB_PHA?rel=0',
        'https://www.youtube.com/shorts/2ZW9QDB_PHA',
      ]) {
        expect(youtubeId(url), '2ZW9QDB_PHA', reason: url);
      }
    });

    test('refuses anything else', () {
      for (final url in ['', 'not a url', 'https://vimeo.com/123456', 'https://www.youtube.com/watch', 'https://www.youtube.com/watch?v=<script>', 'https://evil.com/watch?v=2ZW9QDB_PHA']) {
        expect(youtubeId(url), isNull, reason: url);
      }
    });
  });

  test('thumbnail and autoplaying embed', () {
    expect(youtubeThumbnail('abcDEF_123'), 'https://i.ytimg.com/vi/abcDEF_123/maxresdefault.jpg');
    expect(youtubeThumbnail('abcDEF_123', hq: true), 'https://i.ytimg.com/vi/abcDEF_123/hqdefault.jpg');
    expect(youtubeEmbedUrl('abcDEF_123'), 'https://www.youtube.com/embed/abcDEF_123?autoplay=1&rel=0');
  });
}
