import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n/locale.dart';
import '../../core/theme.dart';
import '../../models/models.dart';

/// How many cards "Similar titles" shows — my-app lib/similar-mix.ts.
const similarTotal = 18;

/// Movies and series alternate (movie first) while both have some; when one
/// runs out the other fills the rest, up to [total]. Many genres have no
/// series (TMDB's TV genres have no Horror or Thriller). Same as my-app's
/// mixSimilar.
List<T> mixSimilar<T>(List<T> movies, List<T> series, [int total = similarTotal]) {
  final out = <T>[];
  var m = 0;
  var s = 0;
  while (out.length < total && (m < movies.length || s < series.length)) {
    final takeMovie = m < movies.length && (s >= series.length || m <= s);
    out.add(takeMovie ? movies[m++] : series[s++]);
  }
  return out;
}

/// "Как да гледам … онлайн?" — the same text as my-app lib/watch-guide.ts.
({String heading, String text}) watchGuide({
  required String title,
  String? originalTitle,
  String? releaseDate,
  required List<String> genres,
  required List<String> cast,
  bool hasBgAudio = false,
  int seasons = 0,
  required bool isSeries,
  required AppLocale locale,
}) {
  final name = title.trim();
  final original = originalTitle != null && originalTitle.trim().isNotEmpty && originalTitle.trim() != name ? originalTitle.trim() : null;
  final year = RegExp(r'^\d{4}').hasMatch(releaseDate ?? '') ? releaseDate!.substring(0, 4) : null;
  final genreList = genres.where((g) => g.isNotEmpty).toSet().take(3).toList();
  final castList = cast.map((c) => c.trim()).where((c) => c.isNotEmpty).toSet().take(3).toList();
  final seasonCount = isSeries && seasons > 0 ? seasons : 0;

  String joinList(List<String> items, String and) =>
      items.length <= 1 ? items.join() : '${items.sublist(0, items.length - 1).join(', ')} $and ${items.last}';

  if (locale == AppLocale.en) {
    final parts = [
      '$name${original != null ? ' ($original)' : ''} is a ${genreList.isNotEmpty ? '${genreList.join(', ').toLowerCase()} ' : ''}${isSeries ? 'series' : 'movie'}${year != null ? ' from $year' : ''}${castList.isNotEmpty ? ' starring ${joinList(castList, 'and')}' : ''}.',
      'On AuroraFlix you can watch it online for free${hasBgAudio ? ' with Bulgarian audio (dub) and Bulgarian subtitles' : ' with Bulgarian subtitles'}, in HD, on your phone, computer or TV.',
      if (seasonCount > 0) 'All ${seasonCount == 1 ? 'episodes of the season' : '$seasonCount seasons'} are listed above.',
      "If a player doesn't start, pick another one from the list above the video.",
    ];
    return (heading: 'How to watch $name online?', text: parts.join(' '));
  }

  final parts = [
    '$name${original != null ? ' ($original)' : ''} е ${isSeries ? 'сериал' : 'филм'}${year != null ? ' от $year г.' : ''}${genreList.isNotEmpty ? ', жанр ${joinList(genreList, 'и')}' : ''}${castList.isNotEmpty ? ', с участието на ${joinList(castList, 'и')}' : ''}.',
    'В AuroraFlix го гледаш онлайн безплатно${hasBgAudio ? ' с БГ аудио (български дублаж) и БГ субтитри' : ' с БГ субтитри'}, в HD качество, на телефон, компютър или телевизор.',
    if (seasonCount == 1) 'Всички епизоди от сезона са подредени по-горе.',
    if (seasonCount > 1) 'Всички $seasonCount сезона и техните епизоди са подредени по-горе.',
    'Ако един плейър не тръгва, избери друг от списъка над видеото.',
  ];
  return (heading: 'Как да гледам $name онлайн?', text: parts.join(' '));
}

/// The website's WatchGuideSection, below the facts.
class WatchGuideSection extends ConsumerWidget {
  const WatchGuideSection({super.key, required this.record});

  final CinemaRecord record;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translatorProvider);
    final guide = watchGuide(
      title: record.title,
      originalTitle: record.originalTitle,
      releaseDate: record.releaseDate,
      genres: [for (final genre in record.genreList) t.genre(genre)],
      cast: [for (final actor in record.castList) actor.nameInRealLife],
      hasBgAudio: record.hasBgAudio,
      seasons: {for (final episode in record.allEpisodes) if (episode.season != null && episode.season!.isNotEmpty) episode.season}.length,
      isSeries: record.isSeries,
      locale: t.locale,
    );

    // `px-4 pb-14`, heading `mb-3 text-lg font-semibold`, text `text-sm text-foreground/65`.
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 56),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            guide.heading,
            style: display(const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, letterSpacing: -0.3, color: AppColors.foreground)),
          ),
          const SizedBox(height: 12),
          Text(
            guide.text,
            style: TextStyle(fontSize: 14, height: 1.625, color: AppColors.foreground.withValues(alpha: 0.65)),
          ),
        ],
      ),
    );
  }
}
