import 'package:flutter_test/flutter_test.dart';
import 'package:auroraflix/widgets/fade_in_image.dart';

void main() {
  group('fadesIn', () {
    test('a cached image (first frame within 120 ms) just appears', () {
      expect(fadesIn(Duration.zero), isFalse);
      expect(fadesIn(const Duration(milliseconds: 119)), isFalse);
    });

    test('an image the visitor watched load fades in', () {
      expect(fadesIn(instantLoad), isTrue);
      expect(fadesIn(const Duration(seconds: 2)), isTrue);
    });
  });
}
