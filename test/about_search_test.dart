import 'package:auroraflix/models/models.dart';
import 'package:auroraflix/router.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('search by description (?about=)', () {
    test('cleanAbout: one space between words, 200 characters at most', () {
      expect(cleanAbout('  обир   в\n казино '), 'обир в казино');
      expect(cleanAbout('   '), '');
      expect(cleanAbout(null), '');
      expect(cleanAbout('я' * 300).length, 200);
    });

    test('round-trips through the URL and reaches the API filters', () {
      final query = CatalogQuery.fromUri(RecordType.movie, Uri.parse('/movies?about=%D0%BE%D0%B1%D0%B8%D1%80%20%20%D0%B2%20%D0%BA%D0%B0%D0%B7%D0%B8%D0%BD%D0%BE&year=2020'));
      expect(query.about, 'обир в казино');
      expect(query.filters.about, 'обир в казино');
      final again = CatalogQuery.fromUri(RecordType.movie, Uri.parse(query.location()));
      expect(again, query);
    });

    test('a filter change keeps it; removing it drops it; it starts over at page 1', () {
      const query = CatalogQuery(type: RecordType.series, about: 'space trip', page: 3);
      final withYear = query.copyWith(year: () => '2024');
      expect(withYear.about, 'space trip');
      expect(withYear.page, 1);
      expect(query.copyWith(about: () => null).about, isNull);
      expect(CatalogQuery.fromUri(RecordType.series, Uri.parse('/series?about=%20%20')).about, isNull);
    });
  });
}
