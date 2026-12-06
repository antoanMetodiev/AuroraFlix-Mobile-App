import 'package:auroraflix/screens/catalog/auto_order_notice.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('an order is remembered for 2 minutes only', () {
    final now = DateTime(2026, 12, 6, 12);
    final orderedAt = {'series:the purple network': now};
    expect(wasRecentlyOrdered(orderedAt, 'series:the purple network', now.add(const Duration(seconds: 30))), isTrue);
    expect(wasRecentlyOrdered(orderedAt, 'series:the purple network', now.add(const Duration(minutes: 3))), isFalse);
    expect(wasRecentlyOrdered(orderedAt, 'series:other', now), isFalse);
  });
}
