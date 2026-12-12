import '../../core/api/paginated.dart';

bool matchesNeedle(String? value, String needle) {
  final q = needle.trim().toLowerCase();
  if (q.isEmpty) return true;
  return (value ?? '').toLowerCase().contains(q);
}

bool matchesAnyNeedle(Iterable<String?> values, String needle) {
  final q = needle.trim().toLowerCase();
  if (q.isEmpty) return true;
  for (final value in values) {
    if ((value ?? '').toLowerCase().contains(q)) return true;
  }
  return false;
}

bool matchesStatus(String? value, String? status) {
  if (status == null || status.trim().isEmpty) return true;
  return (value ?? '').toLowerCase() == status.trim().toLowerCase();
}

bool matchesDateRange(
  String? date, {
  String? from,
  String? to,
}) {
  if ((from == null || from.isEmpty) && (to == null || to.isEmpty)) {
    return true;
  }
  if (date == null || date.isEmpty) return false;
  final d = date.length >= 10 ? date.substring(0, 10) : date;
  if (from != null && from.isNotEmpty && d.compareTo(from) < 0) return false;
  if (to != null && to.isNotEmpty && d.compareTo(to) > 0) return false;
  return true;
}

Paginated<T> paginateItems<T>(
  List<T> items, {
  int page = 1,
  int perPage = 15,
}) {
  final safePage = page < 1 ? 1 : page;
  final total = items.length;
  final lastPage = total == 0 ? 1 : ((total - 1) ~/ perPage) + 1;
  final clampedPage = safePage > lastPage ? lastPage : safePage;
  final start = (clampedPage - 1) * perPage;
  final slice = start >= total
      ? <T>[]
      : items.skip(start).take(perPage).toList(growable: false);
  return Paginated<T>(
    items: slice,
    currentPage: clampedPage,
    lastPage: lastPage,
    perPage: perPage,
    total: total,
  );
}

/// Live API pages only — never substitutes sample/demo rows when empty.
/// Non-empty live pages still drop rows that fail [matches] (API filter gaps).
/// [samples] is ignored (kept so call sites can drop it gradually).
Paginated<T> resolveFilteredPage<T>({
  required Paginated<T> live,
  List<T> samples = const [],
  required bool Function(T item) matches,
  int page = 1,
  int perPage = 15,
}) {
  if (live.isEmpty) {
    return Paginated<T>(
      items: const [],
      currentPage: 1,
      lastPage: 1,
      perPage: perPage,
      total: 0,
    );
  }
  final filtered = live.items.where(matches).toList(growable: false);
  if (filtered.length == live.items.length) return live;
  return Paginated<T>(
    items: filtered,
    currentPage: live.currentPage,
    lastPage: live.lastPage,
    perPage: live.perPage,
    total: filtered.length,
  );
}
