/// Paging a list already in memory, in place (the actor's filmography;
/// website: lib/paginate.ts). Pages are 1-based; a page past the end falls
/// back to the last one.
int pageCount(int total, int pageSize) => total <= 0 ? 1 : (total + pageSize - 1) ~/ pageSize;

int clampPage(int page, int total, int pageSize) => page.clamp(1, pageCount(total, pageSize));

List<T> pageItems<T>(List<T> items, int page, int pageSize) {
  final current = clampPage(page, items.length, pageSize);
  final start = (current - 1) * pageSize;
  return items.sublist(start, (start + pageSize).clamp(0, items.length));
}
