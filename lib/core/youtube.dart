/// YouTube trailer links → video id, thumbnail and embed URL — the same as
/// my-app's lib/youtube.ts. The trailer shows its thumbnail with a play
/// button; YouTube's player (a WebView with ≈1 MB of JavaScript) loads only
/// on tap.
library;

final _id = RegExp(r'^[A-Za-z0-9_-]{6,20}$');

/// The video id from a watch / youtu.be / embed / shorts link, or null.
String? youtubeId(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null || !uri.hasScheme) return null;
  final host = uri.host.replaceFirst(RegExp(r'^(www\.|m\.)'), '');
  String? id;
  if (host == 'youtu.be') {
    id = uri.pathSegments.isEmpty ? null : uri.pathSegments.first;
  } else if (host == 'youtube.com' || host == 'youtube-nocookie.com') {
    if (uri.path == '/watch') {
      id = uri.queryParameters['v'];
    } else if (uri.pathSegments.length >= 2 && const {'embed', 'shorts', 'v'}.contains(uri.pathSegments[0])) {
      id = uri.pathSegments[1];
    }
  }
  return id != null && _id.hasMatch(id) ? id : null;
}

/// hqdefault exists for every video (maxresdefault does not).
String youtubeThumbnail(String id) => 'https://i.ytimg.com/vi/$id/hqdefault.jpg';

/// The player, started right away (the viewer just tapped play).
String youtubeEmbedUrl(String id) => 'https://www.youtube.com/embed/$id?autoplay=1&rel=0';
