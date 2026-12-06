import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dates.dart';
import '../../core/i18n/locale.dart';
import '../../core/navigation.dart';
import '../../core/theme.dart';
import '../../core/tmdb.dart';
import '../../core/youtube.dart';
import '../../models/models.dart';
import '../../shell/site_header.dart';
import '../../widgets/embed_frame/embed_frame.dart';
import '../../widgets/fade_in_image.dart';
import '../../widgets/image_lightbox.dart';
import '../../widgets/pressable.dart';
import '../../widgets/rating_ring.dart';
import '../../widgets/record_actions.dart';
import '../../widgets/section_heading.dart';
import '../../widgets/video_width.dart';
import '../../widgets/watch_now_button.dart';
import '../../widgets/title_accent.dart';

/// The top of a title page (website: DetailsHeader): a cinematic backdrop
/// banner with the title, year, tagline, genre chips, date and rating ring
/// over layered gradients; below it the poster, the overview and the
/// watchlist / like buttons.
class DetailsHeader extends ConsumerWidget {
  const DetailsHeader({super.key, required this.record, this.onWatch});

  final CinemaRecord record;

  /// Glides down to the player; null hides the "Watch now" button (nothing
  /// to play).
  final VoidCallback? onWatch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final screenHeight = MediaQuery.sizeOf(context).height;
    final accent = TitleAccentScope.of(context);
    final tint = TitleAccentScope.maybeOf(context);
    final chipStyle = TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.white.withValues(alpha: 0.8));

    Widget chip(String text, {VoidCallback? onTap}) => Pressable(
      onTap: onTap,
      pressedScale: 0.96,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: accent.withValues(alpha: 0.22)),
        ),
        child: Text(text, style: chipStyle),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          // Starts at the very top of the screen, under the floating header —
          // so it's taller by the header's height (same as the site's -mt-16).
          height: (screenHeight * 0.46).clamp(320, double.infinity) + SiteHeader.reservedHeight(context),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (record.backgroundImgURL != null) AuroraImage(url: tmdbImage(record.backgroundImgURL, TmdbSize.w1280)),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [Colors.black, Color(0x59000000), Color(0x1A000000)],
                  ),
                ),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    // Only a light shade at the top, so the photo shows around the
                    // floating header (same as the site).
                    colors: [Color(0x4D000000), Colors.transparent, Colors.transparent],
                    stops: [0, 0.25, 1],
                  ),
                ),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(gradient: LinearGradient(colors: [Color(0x99000000), Colors.transparent, Colors.transparent])),
              ),
              // A wash of the title's own colour rising from the bottom-left (website: .accent-banner-wash).
              if (tint != null)
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(-0.7, 1),
                      radius: 0.9,
                      colors: [tint.withValues(alpha: 0.28), Colors.transparent],
                    ),
                  ),
                ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 24,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        text: record.title,
                        children: [
                          if (record.year != null)
                            TextSpan(
                              text: ' (${record.year})',
                              style: TextStyle(fontWeight: FontWeight.w400, color: Colors.white.withValues(alpha: 0.55)),
                            ),
                        ],
                      ),
                      style: display(
                        const TextStyle(
                          fontSize: 36,
                          height: 1.05,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.6,
                          color: Colors.white,
                          shadows: [Shadow(color: Color(0xB3000000), blurRadius: 12, offset: Offset(0, 2))],
                        ),
                      ),
                    ),
                    // The original (English) title under a translated one.
                    if (record.originalTitle != null && record.originalTitle!.isNotEmpty && record.originalTitle != record.title)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          record.originalTitle!,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Colors.white.withValues(alpha: 0.6),
                            shadows: const [Shadow(color: Color(0xB3000000), blurRadius: 8, offset: Offset(0, 2))],
                          ),
                        ),
                      ),
                    if (record.specialText != null && record.specialText!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          record.specialText!,
                          style: display(TextStyle(fontSize: 17, fontStyle: FontStyle.italic, color: Colors.white.withValues(alpha: 0.75))),
                        ),
                      ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        for (final genre in record.genreList)
                          chip(ref.watch(translatorProvider).genre(genre), onTap: () => openGenre(context, record.type, genre)),
                        if (record.releaseDate != null) chip(formatReleaseDate(record.releaseDate, ref.watch(localeProvider).name)),
                        if (record.rating != null) RatingRing(value: record.rating!, size: RatingRingSize.sm),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        // The overview, over a fade from the banner's black bottom edge into
        // the page background (DetailsBackground) — no hard line between them.
        Stack(
          clipBehavior: Clip.none,
          children: [
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 320,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AppColors.background, Color(0xB3000000), Colors.transparent],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 32, 16, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (record.posterImgURL != null)
                    Container(
                      width: 128,
                      height: 192,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.black.withValues(alpha: 0.4), width: 2),
                        boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.45), blurRadius: 28, spreadRadius: -4)],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: AuroraImage(url: tmdbImage(record.posterImgURL, TmdbSize.w780)),
                    ),
                  const SizedBox(height: 24),
                  if (record.description != null && record.description!.isNotEmpty) ...[
                    Text(
                      ref.watch(translatorProvider)('details.overview').toUpperCase(),
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 1.6, color: AppColors.fg(0.45)),
                    ),
                    const SizedBox(height: 8),
                    Text(record.description!, style: TextStyle(fontSize: 16, height: 1.75, color: AppColors.fg(0.8))),
                    const SizedBox(height: 12),
                  ],
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (onWatch != null) WatchNowButton(isSeries: record.isSeries, onTap: onWatch!),
                      WatchlistButton(record: record),
                      LikeButton(record: record),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// "Trailer" — the YouTube trailer in a rounded 16:9 card: its thumbnail and
/// a play button first; YouTube's player (a WebView) loads only on tap, like
/// the site (my-app trailer-section.tsx).
class TrailerSection extends ConsumerStatefulWidget {
  const TrailerSection({super.key, required this.trailerUrl});

  final String trailerUrl;

  @override
  ConsumerState<TrailerSection> createState() => _TrailerSectionState();
}

class _TrailerSectionState extends ConsumerState<TrailerSection> {
  bool _playing = false;

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(translatorProvider);
    final id = youtubeId(widget.trailerUrl);
    if (id == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 64),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeading(t('sections.trailer')),
          Center(
            child: SizedBox(
              width: wideVideoWidth(context),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF050505),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.55), blurRadius: 60, offset: const Offset(0, 20))],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _playing
                      ? EmbedFrame(url: youtubeEmbedUrl(id))
                      : Semantics(
                          button: true,
                          label: t('sections.playTrailer'),
                          child: GestureDetector(
                            key: const Key('trailer-play'),
                            behavior: HitTestBehavior.opaque,
                            onTap: () => setState(() => _playing = true),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Opacity(
                                  opacity: 0.9,
                                  // maxres (sharp); a video without one 404s → hq.
                                  child: Image.network(
                                    youtubeThumbnail(id),
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Image.network(youtubeThumbnail(id, hq: true), fit: BoxFit.cover),
                                  ),
                                ),
                                const ColoredBox(color: Color(0x40000000)),
                                Center(
                                  child: Container(
                                    width: 64,
                                    height: 64,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.9),
                                      shape: BoxShape.circle,
                                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.5), blurRadius: 30, offset: const Offset(0, 8))],
                                    ),
                                    child: const Padding(
                                      padding: EdgeInsets.only(left: 3),
                                      child: Icon(Icons.play_arrow_rounded, size: 40, color: Colors.black),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Top Cast" — a sideways row of actor cards; each opens the actor page.
class CastSection extends ConsumerWidget {
  const CastSection({super.key, required this.cast, this.backgroundPath});

  final List<Actor> cast;

  /// The details screen's background, handed on to the actor screen.
  final String? backgroundPath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translatorProvider);
    // No cast (actors without a photo are not kept): say so, like the site.
    if (cast.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 64),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeading(t('sections.topCast'), padding: const EdgeInsets.symmetric(horizontal: 16)),
            Container(
              key: const ValueKey('no-cast'),
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.03),
                border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(t('sections.noCast'), style: TextStyle(fontSize: 14, color: Colors.white.withValues(alpha: 0.6))),
            ),
          ],
        ),
      );
    }
    const cardWidth = 152.0;

    return Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 64),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeading(t('sections.topCast'), padding: const EdgeInsets.symmetric(horizontal: 16)),
              SizedBox(
                // Room above and below the cards for their white glow.
                height: cardWidth * 1.5 + 12 + 24,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  clipBehavior: Clip.none,
                  itemCount: cast.length,
                  separatorBuilder: (context, index) => const SizedBox(width: 16),
                  itemBuilder: (context, index) => _ActorCard(
                    actor: cast[index],
                    backgroundPath: backgroundPath,
                    width: cardWidth,
                    ageLabel: (age) => t('actor.ageShort', {'age': age}),
                  ),
                ),
              ),
            ],
          ),
        );
  }
}

/// The website's ActorCard at phone width: a 2:3 portrait with the name and
/// age over the photo, on a dark fade, with a soft white glow. The site's
/// hover panel (birthplace, bio, "view profile") has no hover to live on
/// here — a tap opens the actor page, same as before.
class _ActorCard extends StatelessWidget {
  const _ActorCard({required this.actor, required this.width, required this.ageLabel, this.backgroundPath});

  final Actor actor;
  final String? backgroundPath;
  final double width;
  final String Function(String age) ageLabel;

  @override
  Widget build(BuildContext context) {
    final age = calculateAge(actor.birthday);

    return Pressable(
      onTap: () => openActor(context, actor, backgroundPath: backgroundPath),
      semanticLabel: actor.nameInRealLife,
      child: Container(
        width: width,
        height: width * 1.5,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          boxShadow: [BoxShadow(color: Colors.white.withValues(alpha: 0.12), blurRadius: 24, spreadRadius: -10, offset: const Offset(0, 10))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            AuroraImage(url: actor.imageURL != null ? tmdbImage(actor.imageURL, TmdbSize.w342) : fallbackActorImage),
            // So the name reads over any photo.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Color(0xE6000000), Color(0x26000000), Colors.transparent],
                  stops: [0, 0.5, 1],
                ),
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    actor.nameInRealLife,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.3,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      shadows: [Shadow(color: Color(0xCC000000), blurRadius: 8, offset: Offset(0, 2))],
                    ),
                  ),
                  if (age.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        ageLabel(age),
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Colors.white.withValues(alpha: 0.65)),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Stills" — backdrops only (the posters tab was dropped 2026-12-03, as on
/// the website), a 2-column grid of 8 with "Load More", each opening the
/// lightbox on that picture.
class ImageGallery extends ConsumerStatefulWidget {
  const ImageGallery({super.key, required this.images});

  final List<MediaImage> images;

  @override
  ConsumerState<ImageGallery> createState() => _ImageGalleryState();
}

class _ImageGalleryState extends ConsumerState<ImageGallery> {
  static const _pageSize = 8;

  int _visibleCount = _pageSize;

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(translatorProvider);
    final allOfType = widget.images.where((image) => image.imageType == ImageType.backdrop).toList();
    if (allOfType.isEmpty) return const SizedBox.shrink();

    final visible = allOfType.take(_visibleCount).toList();
    final expanded = visible.length == allOfType.length && allOfType.length > _pageSize;
    const aspect = 21.3 / 11.8;

    return Padding(
          padding: const EdgeInsets.fromLTRB(16, 64, 16, 96),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  SectionHeading(t('sections.backdrops'), spacing: 0),
                  const SizedBox(width: 12),
                  Text(
                    '${allOfType.length}',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.fg(0.4), fontFeatures: const [FontFeature.tabularFigures()]),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              LayoutBuilder(
                  builder: (context, constraints) {
                    final width = (constraints.maxWidth - 16) / 2;
                    return Wrap(
                      spacing: 16,
                      runSpacing: 16,
                      children: [
                        for (var i = 0; i < visible.length; i++)
                          Pressable(
                            onTap: () => showImageLightbox(
                              context,
                              paths: visible.map((image) => image.imageURL).toList(),
                              initialIndex: i,
                              shape: LightboxShape.backdrop,
                            ),
                            pressedScale: 0.95,
                            child: Container(
                              width: width,
                              height: width / aspect,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.05),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: AuroraImage(url: tmdbImage(visible[i].imageURL, TmdbSize.w780)),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              if (allOfType.length > _pageSize)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 48),
                    child: Pressable(
                      onTap: () => setState(() => _visibleCount = expanded ? _pageSize : _visibleCount + _pageSize),
                      child: Container(
                        width: 160,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppColors.fg(0.25)),
                        ),
                        child: Text(
                          (expanded ? t('sections.showLess') : t('sections.loadMore')).toUpperCase(),
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 1.2, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
  }
}

