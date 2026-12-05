import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:auroraflix/core/i18n/dictionary.g.dart';
import 'package:auroraflix/core/i18n/locale.dart';
import 'package:auroraflix/screens/details/player_section.dart';

// UI-UX.md §8 (2026-12-05), same as my-app lib/ux-quick-fixes.test.ts.
void main() {
  testWidgets('ServerTip tells where the Server button is (Bulgarian)', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [translatorProvider.overrideWithValue(const Translator(AppLocale.bg))],
        child: const MaterialApp(home: Scaffold(body: ServerTip())),
      ),
    );
    expect(find.text('Лоша картина или разминати субтитри?'), findsOneWidget);
    expect(find.textContaining('„Сървър“ горе вляво'), findsOneWidget);
  });

  test('EmbedMaster is the best-quality player', () {
    expect(bestQualityPlayer, 5);
    expect(dictionary['player.bestQuality']?['bg'], 'Най-добро качество');
  });

  test('the over-the-picture hint is two short steps on two lines', () {
    for (final locale in ['bg', 'en']) {
      final lines = dictionary['player.manualSubsSteps']![locale]!.split('\n');
      expect(lines, hasLength(2), reason: locale);
      expect(lines[0], startsWith('1. '));
      expect(lines[1], startsWith('2. '));
    }
  });

  test('the details header says Описание, not OVERVIEW', () {
    expect(dictionary['details.overview']?['bg'], 'Описание');
  });
}
