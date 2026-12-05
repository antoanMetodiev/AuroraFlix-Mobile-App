// Social / official-page pills on details and actor screens carry each
// network's color, like the website's lib/brand-chips.ts.
import 'package:auroraflix/widgets/brand_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('brand colors match the website', () {
    expect(brandChipStyle(ChipBrand.imdb).tint, const Color(0xFFF5C518));
    expect(brandChipStyle(ChipBrand.imdb).onFill, Colors.black);
    expect(brandChipStyle(ChipBrand.facebook).tint, const Color(0xFF1877F2));
    expect(brandChipStyle(ChipBrand.instagram).fill, isA<LinearGradient>());
    expect(brandChipStyle(ChipBrand.youtube).tint, const Color(0xFFFF0000));
    expect(brandChipStyle(ChipBrand.homepage).tint, Colors.white);
  });

  testWidgets('a chip shows its label and a brand-colored icon', (tester) async {
    Color? iconColor;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BrandChip(
            brand: ChipBrand.imdb,
            label: 'IMDb',
            url: 'https://www.imdb.com/',
            icon: (color) {
              iconColor = color;
              return const SizedBox(width: 15, height: 15);
            },
          ),
        ),
      ),
    );
    expect(find.text('IMDb'), findsOneWidget);
    expect(iconColor, const Color(0xFFF5C518));
  });
}
