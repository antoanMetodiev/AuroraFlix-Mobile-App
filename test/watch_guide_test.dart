import 'package:flutter_test/flutter_test.dart';
import 'package:auroraflix/core/i18n/locale.dart';
import 'package:auroraflix/screens/details/watch_guide.dart';

List<String> range(String prefix, int n) => [for (var i = 0; i < n; i++) '$prefix$i'];

void main() {
  group('mixSimilar (same as my-app lib/similar-mix.test.ts)', () {
    test('alternates movie, series when both have plenty', () {
      final mixed = mixSimilar(range('m', 20), range('s', 20));
      expect(mixed.length, similarTotal);
      expect(mixed.take(4), ['m0', 's0', 'm1', 's1']);
    });

    test('fills the whole row with movies when there are no series (horror)', () {
      final mixed = mixSimilar(range('m', 40), <String>[]);
      expect(mixed.length, similarTotal);
      expect(mixed.every((x) => x.startsWith('m')), isTrue);
    });

    test('movies take over once the few series run out', () {
      expect(mixSimilar(range('m', 40), range('s', 2)).take(6), ['m0', 's0', 'm1', 's1', 'm2', 'm3']);
    });

    test('small catalog and empty', () {
      expect(mixSimilar(range('m', 3), range('s', 1)).length, 4);
      expect(mixSimilar(<String>[], <String>[]), isEmpty);
    });
  });

  group('watchGuide (same text as my-app lib/watch-guide.ts)', () {
    ({String heading, String text}) crawlers({bool bgAudio = false, bool series = false, int seasons = 0, AppLocale locale = AppLocale.bg}) => watchGuide(
          title: 'Пълзящи',
          originalTitle: 'Crawlers',
          releaseDate: '2026-09-24',
          genres: ['Ужаси', 'Трилър'],
          cast: ['Matilda Lutz', 'Гари Антъни Стенет', 'Sam Lucas Smith', 'Gregg Sulkin'],
          hasBgAudio: bgAudio,
          seasons: seasons,
          isSeries: series,
          locale: locale,
        );

    test('question heading, title, original, year, genres and three actors', () {
      final guide = crawlers();
      expect(guide.heading, 'Как да гледам Пълзящи онлайн?');
      expect(
        guide.text,
        startsWith('Пълзящи (Crawlers) е филм от 2026 г., жанр Ужаси и Трилър, с участието на Matilda Lutz, Гари Антъни Стенет и Sam Lucas Smith.'),
      );
      expect(guide.text, isNot(contains('Gregg Sulkin')));
      expect(guide.text, contains('с БГ субтитри'));
      expect(guide.text, isNot(contains('БГ аудио')));
    });

    test('says БГ аудио when dubbed', () {
      expect(crawlers(bgAudio: true).text, contains('с БГ аудио (български дублаж) и БГ субтитри'));
    });

    test('series mention their seasons, movies never', () {
      expect(crawlers(series: true, seasons: 3).text, contains('Всички 3 сезона и техните епизоди'));
      expect(crawlers(series: true, seasons: 1).text, contains('Всички епизоди от сезона'));
      expect(crawlers(seasons: 3).text, isNot(contains('сезон')));
    });

    test('leaves out what it does not know', () {
      final guide = watchGuide(title: 'Inception', originalTitle: 'Inception', genres: [], cast: [], isSeries: false, locale: AppLocale.bg);
      expect(guide.text, startsWith('Inception е филм. '));
      expect(guide.text, isNot(contains('()')));
      expect(guide.text, isNot(contains('null')));
    });

    test('English version', () {
      final guide = watchGuide(
        title: 'Crawlers',
        originalTitle: 'Crawlers',
        releaseDate: '2026-09-24',
        genres: ['Horror', 'Thriller'],
        cast: ['Matilda Lutz'],
        hasBgAudio: true,
        isSeries: false,
        locale: AppLocale.en,
      );
      expect(guide.heading, 'How to watch Crawlers online?');
      expect(guide.text, startsWith('Crawlers is a horror, thriller movie from 2026 starring Matilda Lutz.'));
      expect(guide.text, contains('Bulgarian audio'));
    });
  });
}
