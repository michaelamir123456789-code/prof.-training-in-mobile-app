// media_item.dart:  simple class (Classes & Objects).
// One MediaItem = one movie or one series in the user's list.
// It can be converted to a Map (to save in Firestore) and back.

class MediaItem {
  String id; // the Firestore document id ("" for a new item)
  String title;
  String type; // "Movie" or "Series"
  String status; // "Watchlist", "Watching" or "Watched"
  int rating; // 0 = no rating, 1 to 5 = stars
  String progress; // example: "S2 E5" (only for series)

  MediaItem({
    this.id = "",
    required this.title,
    required this.type,
    required this.status,
    this.rating = 0,
    this.progress = "",
  });

  // Object -> Map : the data we save in the Firestore document.
  Map<String, dynamic> toMap() {
    return {
      "title": title,
      "type": type,
      "status": status,
      "rating": rating,
      "progress": progress,
    };
  }

  // Map -> Object : used when we read a document from Firestore.
  // "??" gives a default value if a field is missing (null safety).
  static MediaItem fromMap(String id, Map<String, dynamic> map) {
    return MediaItem(
      id: id,
      title: map["title"] ?? "",
      type: map["type"] ?? "Movie",
      status: map["status"] ?? "Watchlist",
      rating: map["rating"] ?? 0,
      progress: map["progress"] ?? "",
    );
  }
}
