import 'package:auroraflix/core/year_options.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('yearOptions (my-app lib/year-options.ts)', () {
    test('only the catalog years, newest first', () {
      expect(yearOptions(['2024', '2026', '1999']), ['2026', '2024', '1999']);
    });
    test('every year since 1950 when the list is empty', () {
      final all = yearOptions(const [], now: DateTime(2026, 6));
      expect(all.first, '2026');
      expect(all.last, '1950');
      expect(all.length, 77);
    });
    test('keeps the selected year', () {
      expect(yearOptions(['2020', '2010'], selected: '2015'), ['2020', '2015', '2010']);
      expect(yearOptions(['2020'], selected: '2020'), ['2020']);
      expect(yearOptions(['2020'], selected: 'junk'), ['2020']);
    });
  });

  group('episodeRating', () {
    test('hides ★ 0.0', () {
      for (final r in ['0', '0.0', '', null, 'abc']) {
        expect(episodeRating(r), isNull, reason: '$r');
      }
      expect(episodeRating('7.4'), 7.4);
      expect(episodeRating('0.1'), 0.1);
    });
  });
}
