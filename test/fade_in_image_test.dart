import 'package:flutter_test/flutter_test.dart';
import 'package:auroraflix/widgets/fade_in_image.dart';

void main() {
  group('fadesIn', () {
    test('a cached image (first frame within 120 ms) just appears', () {
      expect(fadesIn(Duration.zero), isFalse);
      expect(fadesIn(const Duration(milliseconds: 119)), isFalse);
    });

    test('an image the user watched load blurs up', () {
      expect(fadesIn(instantLoad), isTrue);
      expect(fadesIn(const Duration(seconds: 2)), isTrue);
    });
  });

  group('blurThumb', () {
    test("takes TMDB's smallest size of the same picture (like the website)", () {
      expect(blurThumb('https://image.tmdb.org/t/p/w500/abc.jpg'), 'https://image.tmdb.org/t/p/w92/abc.jpg');
      expect(blurThumb('https://image.tmdb.org/t/p/original/x/y.png'), 'https://image.tmdb.org/t/p/w92/x/y.png');
    });

    test('nothing for other hosts', () {
      expect(blurThumb('https://res.cloudinary.com/a/b.jpg'), isNull);
      expect(blurThumb(null), isNull);
    });
  });
}
