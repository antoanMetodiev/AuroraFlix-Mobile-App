import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/api/rate_limit.dart';
import '../core/i18n/locale.dart';

/// The site's RateLimitToast: one notice whenever a call hits the per-IP
/// limit, saying what happened, that the whole connection is counted (others
/// on the same network too), and a live countdown. Hides itself when the
/// wait is over. Mounted once from AppShell, bottom-centre above the tab bar.
class RateLimitToast extends ConsumerStatefulWidget {
  const RateLimitToast({super.key, this.notice});

  /// For tests; the app uses the one [rateLimitNotice].
  final RateLimitNotice? notice;

  @override
  ConsumerState<RateLimitToast> createState() => _RateLimitToastState();
}

class _RateLimitToastState extends ConsumerState<RateLimitToast> {
  RateLimitNotice get _notice => widget.notice ?? rateLimitNotice;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _notice.addListener(_changed);
    _changed();
  }

  @override
  void dispose() {
    _notice.removeListener(_changed);
    _ticker?.cancel();
    super.dispose();
  }

  void _changed() {
    _ticker?.cancel();
    _ticker = null;
    if (_notice.value != null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (_notice.secondsLeft() == 0) {
          _notice.dismiss();
        } else if (mounted) {
          setState(() {});
        }
      });
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final seconds = _notice.secondsLeft();
    if (_notice.value == null || seconds == 0) return const SizedBox.shrink();
    final t = ref.watch(translatorProvider);

    return Semantics(
      liveRegion: true,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 448),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xF2171717),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          boxShadow: const [BoxShadow(color: Color(0xB3000000), blurRadius: 40, offset: Offset(0, 12), spreadRadius: -8)],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), shape: BoxShape.circle),
              child: const Icon(LucideIcons.clock, size: 18, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(t('rateLimit.title'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white)),
                  const SizedBox(height: 4),
                  Text(
                    t('rateLimit.body'),
                    style: TextStyle(fontSize: 12, height: 1.6, color: Colors.white.withValues(alpha: 0.7)),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    t('rateLimit.retryIn', {'seconds': seconds}),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white),
                  ),
                ],
              ),
            ),
            Semantics(
              button: true,
              label: t('rateLimit.close'),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _notice.dismiss,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(LucideIcons.x, size: 16, color: Colors.white.withValues(alpha: 0.6)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
