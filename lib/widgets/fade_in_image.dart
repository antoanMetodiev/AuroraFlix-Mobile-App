import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'package:visibility_detector/visibility_detector.dart';

import '../core/theme.dart';

/// Network image that shows a soft shimmer while loading and fades in once
/// it's there — the website's FadeInImage + SHIMMER_BLUR_DATA_URL. Cached on
/// disk, so a poster seen once never re-downloads.
class AuroraImage extends StatelessWidget {
  const AuroraImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.width,
    this.height,
    this.lazy = false,
  });

  final String? url;
  final BoxFit fit;
  final Alignment alignment;
  final double? width;
  final double? height;

  /// Hold off downloading until the image is actually on screen — the
  /// website's loading="lazy", for long grids built all at once (a Wrap),
  /// where most posters start far below the fold. The shimmer shows until then.
  final bool lazy;

  @override
  Widget build(BuildContext context) {
    final source = url;
    if (source == null || source.isEmpty) return const Shimmer();
    if (lazy) return _LazyLoad(child: _image(source));
    return _image(source);
  }

  Widget _image(String source) => _RevealImage(
        image: auroraImageProvider(source),
        fit: fit,
        alignment: alignment,
        width: width,
        height: height,
      );
}

/// A load that ends this soon after the image was asked for counts as instant
/// (memory or disk cache): it just appears. Same rule as the website
/// (my-app lib/image-reveal.ts INSTANT_MS).
const instantLoad = Duration(milliseconds: 120);

/// Whether an image whose first frame arrived [elapsed] after it was asked
/// for fades in (the visitor watched it load) or simply appears.
bool fadesIn(Duration elapsed) => elapsed >= instantLoad;

/// Shimmer while the image downloads, then a 450 ms fade, but only when the
/// load actually took a while: a cached poster appears at once instead of
/// replaying the fade every time (it made the app feel slower than it was).
class _RevealImage extends StatefulWidget {
  const _RevealImage({required this.image, required this.fit, required this.alignment, this.width, this.height});

  final ImageProvider image;
  final BoxFit fit;
  final Alignment alignment;
  final double? width;
  final double? height;

  @override
  State<_RevealImage> createState() => _RevealImageState();
}

class _RevealImageState extends State<_RevealImage> {
  final Stopwatch _since = Stopwatch()..start();
  bool? _fade;

  @override
  Widget build(BuildContext context) {
    return Image(
      image: widget.image,
      fit: widget.fit,
      alignment: widget.alignment,
      width: widget.width,
      height: widget.height,
      gaplessPlayback: true,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (wasSynchronouslyLoaded) return child;
        if (frame != null) _fade ??= fadesIn(_since.elapsed);
        if (frame != null && _fade == false) return child;
        return Stack(
          fit: StackFit.passthrough,
          children: [
            if (frame == null) const Shimmer(),
            AnimatedOpacity(opacity: frame == null ? 0 : 1, duration: const Duration(milliseconds: 450), curve: auroraEase, child: child),
          ],
        );
      },
      errorBuilder: (context, error, stackTrace) => ColoredBox(color: AppColors.fg(0.05)),
    );
  }
}

/// The same image source [AuroraImage] uses — disk-cached on a phone, the
/// cache-busted CORS fetch in the browser (see AuroraImage) — as a bare
/// [ImageProvider], for widgets that animate the image themselves.
ImageProvider auroraImageProvider(String source) {
  if (kIsWeb) {
    final uri = Uri.parse(source);
    final bustable = const {'image.tmdb.org', 'res.cloudinary.com', 'img.clerk.com'}.contains(uri.host);
    return NetworkImage(
      bustable ? uri.replace(queryParameters: {...uri.queryParameters, 'app': '1'}).toString() : source,
      webHtmlElementStrategy: bustable ? WebHtmlElementStrategy.never : WebHtmlElementStrategy.fallback,
    );
  }
  return CachedNetworkImageProvider(source);
}

/// Shows a [Shimmer] until any part of [child]'s box is on screen, then
/// [child] for good (it isn't unloaded again on scrolling away).
class _LazyLoad extends StatefulWidget {
  const _LazyLoad({required this.child});

  final Widget child;

  @override
  State<_LazyLoad> createState() => _LazyLoadState();
}

class _LazyLoadState extends State<_LazyLoad> {
  final _key = UniqueKey();
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    if (_visible) return widget.child;
    return VisibilityDetector(
      key: _key,
      onVisibilityChanged: (info) {
        if (!_visible && mounted && info.visibleFraction > 0) setState(() => _visible = true);
      },
      child: const Shimmer(),
    );
  }
}

/// Loading placeholder: a faint light band sweeping across a dark tile.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, this.borderRadius = BorderRadius.zero});

  final BorderRadius borderRadius;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final x = _controller.value * 3 - 1.5;
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: widget.borderRadius,
            gradient: LinearGradient(
              begin: Alignment(x - 1, -0.3),
              end: Alignment(x + 1, 0.3),
              colors: [AppColors.fg(0.04), AppColors.fg(0.10), AppColors.fg(0.04)],
            ),
          ),
          child: const SizedBox.expand(),
        );
      },
    );
  }
}
