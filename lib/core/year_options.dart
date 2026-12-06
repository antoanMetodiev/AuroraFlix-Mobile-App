/// The year filter's options on the catalog screens — my-app's
/// lib/year-options.ts: only the years that have titles, newest first; every
/// year back to 1950 when that list is unavailable; a year already chosen
/// always stays selectable.
library;

List<String> yearOptions(List<String> catalogYears, {String? selected, DateTime? now}) {
  final current = (now ?? DateTime.now()).year;
  final base = catalogYears.isNotEmpty ? [...catalogYears] : [for (var y = current; y >= 1950; y--) '$y'];
  if (selected != null && RegExp(r'^\d{4}$').hasMatch(selected) && !base.contains(selected)) base.add(selected);
  final unique = base.toSet().toList()..sort((a, b) => int.parse(b).compareTo(int.parse(a)));
  return unique;
}

/// A real TMDB episode rating (above 0) — "0" / "0.0" / empty hide the badge
/// (my-app: hasEpisodeRating).
double? episodeRating(String? raw) {
  final value = double.tryParse(raw ?? '');
  return value != null && value.isFinite && value > 0 ? value : null;
}
