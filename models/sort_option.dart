// sort_option.dart - the ways the home list can be sorted.
// Sorting is done on the list we already loaded (like the search and the
// filter), so it costs no extra Firestore query.
import 'media_item.dart';

enum SortOption {
  newest("Newest first"),
  oldest("Oldest first"),
  titleAz("Title A-Z"),
  highestRated("Highest rated");

  final String label;
  const SortOption(this.label);

  // [items] must be in the order Firestore sends them: newest first.
  // Returns a NEW list; the original list is not changed.
  static List<MediaItem> sort(List<MediaItem> items, SortOption option) {
    switch (option) {
      case SortOption.newest:
        return List.of(items);

      case SortOption.oldest:
        return items.reversed.toList();

      case SortOption.titleAz:
        List<MediaItem> sorted = List.of(items);
        sorted.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
        return sorted;

      case SortOption.highestRated:
        // Same rating -> keep the newest first. We remember each item's
        // position, because Dart's sort() does not promise to keep the order
        // of equal items.
        List<MapEntry<int, MediaItem>> entries = items.asMap().entries.toList();
        entries.sort((a, b) {
          int byRating = b.value.rating.compareTo(a.value.rating);
          return byRating != 0 ? byRating : a.key.compareTo(b.key);
        });
        return [for (MapEntry<int, MediaItem> e in entries) e.value];
    }
  }
}
