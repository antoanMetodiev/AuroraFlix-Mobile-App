import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/config.dart';
import '../../core/i18n/locale.dart';
import '../../widgets/loader.dart';
import '../../widgets/pressable.dart';
import '../auth/clerk_auth_modal.dart';
import 'player_urls.dart';

/// The request's state (website: SubtitleRequest's Status).
enum _Status { searching, queued, done, none, limited, error }

_Status? _parse(Object? value) => switch (value) {
      'searching' => _Status.searching,
      'queued' => _Status.queued,
      'done' => _Status.done,
      'none' => _Status.none,
      'limited' => _Status.limited,
      _ => null,
    };

/// How often to look again while a request is open.
const _pollEvery = {_Status.searching: Duration(seconds: 5), _Status.queued: Duration(minutes: 1)};

/// Above the players, only when this movie / episode has no Bulgarian
/// subtitle of ours: "Add subtitles" (website: SubtitleRequest, through the
/// same /api/subtitles/request route). Signed-in viewers file a request —
/// OpenSubtitles + Subdl are searched right away, otherwise the title is
/// machine-translated, usually within 15 minutes (the VM's local
/// translation takes requests first). Watches the request while the
/// screen is open and calls [onReady] once the subtitle exists, so the
/// player picks it up by itself.
class SubtitleRequestCard extends ConsumerStatefulWidget {
  const SubtitleRequestCard({super.key, required this.target, required this.onReady});

  final VidsrcRef target;
  final VoidCallback onReady;

  @override
  ConsumerState<SubtitleRequestCard> createState() => _SubtitleRequestCardState();
}

class _SubtitleRequestCardState extends ConsumerState<SubtitleRequestCard> {
  _Status? _status;
  bool _busy = false;
  Timer? _timer;

  Map<String, String> get _params => switch (widget.target) {
        MovieRef(:final tmdbId) => {'type': 'movie', 'tmdbId': tmdbId},
        TvRef(:final tmdbId, :final season, :final episode) => {
            'type': 'series',
            'tmdbId': tmdbId,
            'season': season,
            'episode': episode,
          },
      };

  @override
  void initState() {
    super.initState();
    _check();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// An earlier request for this title (by anyone); then — while it is
  /// open — a look every few seconds / every minute.
  Future<void> _check() async {
    _timer?.cancel();
    try {
      final uri = Uri.parse('$siteUrl/api/subtitles/request').replace(queryParameters: _params);
      final response = await http.get(uri).timeout(const Duration(seconds: 20));
      if (!mounted || response.statusCode != 200) return;
      final status = _parse((jsonDecode(response.body) as Map<String, dynamic>)['status']);
      if (_busy) return;
      setState(() => _status = status);
      _followUp(status);
    } catch (_) {
      // Offline / slow: the button stays as it is.
    }
  }

  void _followUp(_Status? status) {
    if (status == _Status.done) widget.onReady();
    final wait = _pollEvery[status];
    if (wait != null) _timer = Timer(wait, _check);
  }

  Future<void> _request() async {
    setState(() => _busy = true);
    _Status next = _Status.error;
    try {
      final token = await ref.read(authProvider.notifier).getToken();
      final response = await http
          .post(
            Uri.parse('$siteUrl/api/subtitles/request'),
            headers: {'Content-Type': 'application/json', if (token != null) 'Authorization': 'Bearer $token'},
            body: jsonEncode(_params),
          )
          .timeout(const Duration(seconds: 30));
      if (response.statusCode == 429) {
        next = _Status.limited;
      } else if (response.statusCode == 200) {
        next = _parse((jsonDecode(response.body) as Map<String, dynamic>)['status']) ?? _Status.error;
      }
    } catch (_) {
      next = _Status.error;
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _status = next;
    });
    _followUp(next);
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(translatorProvider);
    final signedIn = ref.watch(authProvider.select((auth) => auth.isSignedIn));
    final status = _status;

    Widget icon = const Icon(LucideIcons.captions, size: 20, color: Colors.white);
    var title = t('subRequest.title');
    var text = t('subRequest.hint');
    if (_busy || status == _Status.searching) {
      icon = const Spinner(size: 20);
      title = t('subRequest.searching');
      text = t('subRequest.searchingHint');
    } else if (status == _Status.queued) {
      icon = const Icon(LucideIcons.clock, size: 20, color: Colors.white);
      title = t('subRequest.queued');
      text = t('subRequest.queuedHint');
    } else if (status == _Status.done) {
      icon = const Icon(LucideIcons.check, size: 20, color: Colors.white);
      title = t('subRequest.done');
      text = '';
    } else if (status == _Status.none) {
      icon = const Icon(LucideIcons.circleAlert, size: 20, color: Colors.white);
      title = t('subRequest.none');
      text = t('subRequest.noneHint');
    } else if (status == _Status.limited) {
      icon = const Icon(LucideIcons.circleAlert, size: 20, color: Colors.white);
      text = t('subRequest.limited');
    } else if (status == _Status.error) {
      text = t('subRequest.error');
    }

    final canAsk = !_busy && (status == null || status == _Status.error);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.1)),
                child: icon,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white)),
                    if (text.isNotEmpty)
                      Text(text, style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.6))),
                  ],
                ),
              ),
            ],
          ),
          if (canAsk) ...[
            const SizedBox(height: 12),
            Pressable(
              onTap: signedIn ? _request : () => showClerkAuthModal(context, ClerkAuthMode.signIn),
              semanticLabel: signedIn ? t('subRequest.button') : t('subRequest.signIn'),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999)),
                child: Text(
                  signedIn ? t('subRequest.button') : t('subRequest.signIn'),
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF171717)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
