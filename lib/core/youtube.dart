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

/// maxres = 1280×720 (sharp); not every video has it — YouTube then answers
/// 404 with a 120×90 placeholder. hq = 480×360, always there: the fallback.
String youtubeThumbnail(String id, {bool hq = false}) => 'https://i.ytimg.com/vi/$id/${hq ? 'hq' : 'maxres'}default.jpg';

/// The player, started right away (the viewer just tapped play).
String youtubeEmbedUrl(String id) => 'https://www.youtube.com/embed/$id?autoplay=1&rel=0';
