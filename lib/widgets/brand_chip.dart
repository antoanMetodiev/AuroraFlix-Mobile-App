import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/theme.dart';
import 'pressable.dart';

/// The official-page / social pills on movie, series and actor details,
/// tinted with each network's color (website: lib/brand-chips.ts). At rest:
/// a brand-colored icon on a faint brand border and fill. Phones have no
/// hover, so the site's filled hover state shows while the pill is pressed.
enum ChipBrand { homepage, imdb, facebook, instagram, x, youtube }

/// One brand's colors: [tint] for the border/fill and the pressed fill,
/// [icon] for the logo at rest, [onFill] for the text and logo while filled.
typedef BrandChipStyle = ({Color tint, Color icon, Color onFill, Gradient? fill});

BrandChipStyle brandChipStyle(ChipBrand brand) => switch (brand) {
  ChipBrand.homepage => (tint: Colors.white, icon: AppColors.fg(0.8), onFill: Colors.black, fill: null),
  ChipBrand.imdb => (tint: const Color(0xFFF5C518), icon: const Color(0xFFF5C518), onFill: Colors.black, fill: null),
  ChipBrand.facebook => (tint: const Color(0xFF1877F2), icon: const Color(0xFF4B95F7), onFill: Colors.white, fill: null),
  ChipBrand.instagram => (
    tint: const Color(0xFFDD2A7B),
    icon: const Color(0xFFE4405F),
    onFill: Colors.white,
    fill: const LinearGradient(
      begin: Alignment.bottomLeft,
      end: Alignment.topRight,
      colors: [Color(0xFFF58529), Color(0xFFDD2A7B), Color(0xFF8134AF)],
    ),
  ),
  ChipBrand.x => (tint: Colors.white, icon: Colors.white, onFill: Colors.black, fill: null),
  ChipBrand.youtube => (tint: const Color(0xFFFF0000), icon: const Color(0xFFFF3B3B), onFill: Colors.white, fill: null),
};

class BrandChip extends StatefulWidget {
  const BrandChip({super.key, required this.brand, required this.icon, required this.label, required this.url});

  final ChipBrand brand;

  /// Builds the logo in the color it should have right now.
  final Widget Function(Color color) icon;
  final String label;
  final String url;

  @override
  State<BrandChip> createState() => _BrandChipState();
}

class _BrandChipState extends State<BrandChip> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final style = brandChipStyle(widget.brand);
    final plain = widget.brand == ChipBrand.homepage || widget.brand == ChipBrand.x;
    final textColor = _pressed ? style.onFill : AppColors.fg(plain ? 0.8 : 0.85);
    return Listener(
      onPointerDown: (_) => setState(() => _pressed = true),
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: Pressable(
        onTap: () => launchUrl(Uri.parse(widget.url), mode: LaunchMode.externalApplication),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            color: _pressed && style.fill == null ? style.tint : style.tint.withValues(alpha: plain ? 0.04 : 0.1),
            gradient: _pressed ? style.fill : null,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: _pressed ? style.tint : style.tint.withValues(alpha: plain ? 0.1 : 0.35)),
            boxShadow: _pressed && !plain
                ? [BoxShadow(color: style.tint.withValues(alpha: 0.6), blurRadius: 24, offset: const Offset(0, 8), spreadRadius: -8)]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              widget.icon(_pressed ? style.onFill : style.icon),
              const SizedBox(width: 8),
              Text(
                widget.label,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textColor),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
