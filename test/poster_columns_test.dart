// toPosterColumns — the home screen's "Trending" poster columns.
//
//   flutter test test/poster_columns_test.dart
import 'package:auroraflix/screens/home/trending_showcase.dart';
import 'package:flutter_test/flutter_test.dart';

List<int> range(int n) => [for (var i = 1; i <= n; i++) i];

void main() {
  test('top 5 in 3 columns: no column is one title repeated', () {
    final columns = toPosterColumns(range(5), 3, 4);
    expect(columns.length, 3);
    for (final column in columns) {
      expect(column.toSet().length, 5, reason: '$column');
      for (var i = 1; i < column.length; i++) {
        expect(column[i], isNot(column[i - 1]), reason: 'same poster twice in a row: $column');
      }
    }
  });

  test('columns start at different titles, so side by side they differ', () {
    for (final (n, count) in [(5, 3), (5, 2), (3, 3), (7, 3), (11, 3)]) {
      final columns = toPosterColumns(range(n), count, 4);
      for (var row = 0; row < 4; row++) {
        final across = [for (final column in columns) column[row]];
        expect(across.toSet().length, across.length, reason: 'n=$n row $row: $across');
      }
    }
  });

  test('a long list is split round-robin, each title once', () {
    expect(toPosterColumns(range(12), 3, 4), [
      [1, 4, 7, 10],
      [2, 5, 8, 11],
      [3, 6, 9, 12],
    ]);
  });

  test('fewer titles than columns: fewer columns', () {
    expect(toPosterColumns(range(2), 3, 4).length, 2);
    expect(toPosterColumns(<int>[], 3, 4), isEmpty);
  });
}
