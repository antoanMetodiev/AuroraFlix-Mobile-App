// The actor's filmography is paged 20 a page (website: lib/paginate.ts).
import 'package:auroraflix/core/paginate.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final works = List.generate(63, (i) => i + 1);

  test('63 titles make 4 pages of 20', () {
    expect(pageCount(63, 20), 4);
    expect(pageItems(works, 1, 20), works.sublist(0, 20));
    expect(pageItems(works, 4, 20), [61, 62, 63]);
  });

  test('20 or fewer titles are one page (no pager)', () {
    expect(pageCount(20, 20), 1);
    expect(pageCount(5, 20), 1);
    expect(pageCount(0, 20), 1);
    expect(pageItems(<int>[], 1, 20), isEmpty);
  });

  test('a page past the end shows the last one, nonsense pages the first', () {
    expect(clampPage(9, 63, 20), 4);
    expect(pageItems(works.sublist(0, 25), 3, 20), [21, 22, 23, 24, 25]);
    expect(clampPage(0, 63, 20), 1);
    expect(clampPage(-2, 63, 20), 1);
  });
}
