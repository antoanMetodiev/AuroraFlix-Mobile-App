import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'config.dart';

/// A movie's Bulgarian-dubbed stream, for the БГ аудио player (player 1 when
/// there is one).
///
/// The site only knows which ZenoPlay VidHide embed carries the dub
/// (/api/bg-audio-source/{tmdbId}). VidHide signs its playlist links for the
/// network that asked for them — resolved on a server, a viewer's phone gets
/// 403 — so the embed is read here, on the viewer's own connection: its
/// packed jwplayer config is decoded and the fresh master.m3u8 handed to
/// [bgPlayerUrl]. The browser build can't do this (the embed page sends no
/// CORS headers) and never gets the player.
///
/// The second source, filmi2kEmbedUrl, is a plain embed page (website: БГ
/// аудио 2) and needs none of that.
///
/// Null when the movie has no dub or anything along the way fails — the
/// embed players are still there.
final bgAudioSourceProvider = FutureProvider.family<BgAudioSource?, String>((ref, tmdbId) async {
  if (tmdbId.isEmpty) return null;
  try {
    final source = await http.get(Uri.parse('$siteUrl/api/bg-audio-source/${Uri.encodeComponent(tmdbId)}')).timeout(const Duration(seconds: 20));
    if (source.statusCode != 200) return null;
    final json = jsonDecode(source.body) as Map<String, dynamic>;
    final embedUrl = json['embedUrl'];
    final filmi2k = json['filmi2kEmbedUrl'];

    String? master;
    if (!kIsWeb && embedUrl is String && embedUrl.isNotEmpty) {
      try {
        master = await resolveVidhideMaster(embedUrl);
      } catch (_) {
        // The other source may still be there.
      }
    }
    final embed = filmi2k is String && filmi2k.isNotEmpty ? filmi2k : null;
    return master == null && embed == null ? null : BgAudioSource(master: master, filmi2kEmbedUrl: embed);
  } catch (_) {
    return null;
  }
});

/// A series episode's Bulgarian-dubbed player — website: the same БГ аудио 2
/// slot, from /api/series-bg-audio/{tmdbId}/{season}/{episode} (zamunda.do.am,
/// a videa.hu embed shown as it is). Keyed "tmdbId/season/episode". Null when
/// the episode has no dub.
final seriesBgAudioProvider = FutureProvider.family<BgAudioSource?, String>((ref, key) async {
  try {
    final response = await http.get(Uri.parse('$siteUrl/api/series-bg-audio/$key')).timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) return null;
    final embed = (jsonDecode(response.body) as Map<String, dynamic>)['filmi2kEmbedUrl'];
    return embed is String && embed.isNotEmpty ? BgAudioSource(filmi2kEmbedUrl: embed) : null;
  } catch (_) {
    return null;
  }
});

/// Our own licensed copy of a movie (website: lib/self-hosted-media.ts — a
/// file in our storage, found by the TMDB id in its name): a link that
/// expires, from /api/own-media/{tmdbId}. Null when there is none. Played by
/// [ownPlayerUrl] as player 1, before the other БГ аудио players.
final ownMediaProvider = FutureProvider.family<String?, String>((ref, tmdbId) async {
  if (tmdbId.isEmpty) return null;
  try {
    final response = await http.get(Uri.parse('$siteUrl/api/own-media/${Uri.encodeComponent(tmdbId)}')).timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) return null;
    final url = (jsonDecode(response.body) as Map<String, dynamic>)['url'];
    return url is String && url.startsWith('https://') ? url : null;
  } catch (_) {
    return null;
  }
});

/// Our player page for a direct file (bg-player.html's `file` mode).
String ownPlayerUrl(String file, {String? subtitleUrl, String? title, int? startAt}) {
  final fragment = <String, String>{'file': file, 'sub': ?subtitleUrl, 'title': ?title, if (startAt != null) 'start': '$startAt'};
  return '$siteUrl/bg-player.html#${Uri(queryParameters: fragment).query}';
}

class BgAudioSource {
  const BgAudioSource({this.master, this.filmi2kEmbedUrl});

  /// ZenoPlay's stream, for our own player page.
  final String? master;

  /// filmi2k's player, shown as it is.
  final String? filmi2kEmbedUrl;
}

const _userAgent = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:130.0) Gecko/20100101 Firefox/130.0';

/// The embed's HLS master playlist URL, checked to really be one.
Future<String?> resolveVidhideMaster(String embedUrl) async {
  final embed = Uri.parse(embedUrl);
  final page = await http.get(embed, headers: {'User-Agent': _userAgent, 'Referer': 'https://zenoplay.to/'}).timeout(const Duration(seconds: 20));
  if (page.statusCode != 200) return null;
  final config = unpackPacked(page.body) ?? page.body;

  // var links={"hls3":"…/master.txt","hls2":"…/master.m3u8?t=…","hls4":"/stream/…/master.m3u8"}
  for (final key in const ['hls2', 'hls4', 'hls3']) {
    final match = RegExp('"$key"\\s*:\\s*"([^"]+)"').firstMatch(config);
    if (match == null) continue;
    final link = embed.resolve(match.group(1)!.replaceAll(r'\/', '/'));
    try {
      final master = await http.get(link, headers: {'User-Agent': _userAgent, 'Referer': embedUrl}).timeout(const Duration(seconds: 20));
      if (master.statusCode == 200 && master.body.startsWith('#EXTM3U')) return link.toString();
    } catch (_) {
      // Try the next link.
    }
  }
  return null;
}

/// Our player page on the site for that stream (my-app/public/bg-player.html);
/// the links go in the fragment, so they never reach the server.
String bgPlayerUrl(String master, {String? subtitleUrl, String? title, int? startAt}) {
  final fragment = <String, String>{'master': master, 'sub': ?subtitleUrl, 'title': ?title, if (startAt != null) 'start': '$startAt'};
  return '$siteUrl/bg-player.html#${Uri(queryParameters: fragment).query}';
}

const _packerAlphabet = '0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ';

/// Decodes Dean Edwards' p,a,c,k,e,d packer without running it:
/// `eval(function(p,a,c,k,e,d){…}('<payload>',<radix>,<count>,'<w0|w1|…>'.split('|')…))`.
/// Every word in the payload is a number in base `radix` indexing the keyword
/// list; an empty keyword means the word stands for itself.
String? unpackPacked(String page) {
  final match = RegExp(r"\}\s*\(\s*'((?:[^'\\]|\\.)*)'\s*,\s*(\d+)\s*,\s*(\d+)\s*,\s*'((?:[^'\\]|\\.)*)'\.split\('\|'\)").firstMatch(page);
  if (match == null) return null;

  final payload = match.group(1)!.replaceAllMapped(RegExp(r'\\(.)'), (m) => m.group(1)!);
  final radix = int.parse(match.group(2)!);
  final keywords = match.group(4)!.split('|');

  int decode(String word) {
    var value = 0;
    for (final char in word.split('')) {
      final digit = _packerAlphabet.indexOf(char);
      if (digit < 0 || digit >= radix) return -1;
      value = value * radix + digit;
    }
    return value;
  }

  return payload.replaceAllMapped(RegExp(r'\b\w+\b'), (m) {
    final word = m.group(0)!;
    final index = decode(word);
    return index >= 0 && index < keywords.length && keywords[index].isNotEmpty ? keywords[index] : word;
  });
}
