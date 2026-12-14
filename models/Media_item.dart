// media_item.dart da el file el model (blueprint) 3lshan el data el han3melha save fel Firestore.
// One MediaItem = one movie or one series in the user's list.
// el object momken yet7awel le Map (key-value pairs) 3lshan yet3mel save fel Firestore.

class MediaItem {
  String id; // el Firestore document id ("" for a new item)
  String title;
  String type; // "Movie" wala "Series"
  String status; // "Watchlist", "Watching" or "Watched"
  int rating; // 0 = no rating, 1 to 5 = stars
  String progress; // example: "S2 E5" (only for series)

// constructor: 3lshan ne3mel object men el class da, lazm n3ml constructor.
  MediaItem({
    this.id = "",
    required this.title,
    required this.type,
    required this.status,
    this.rating = 0,
    this.progress = "",
  });

  // Object -> Map : el data el han3melha save in the Firestore document.
  // ba7ot value le kol key
  Map<String, dynamic> toMap() {
    return {
      "title": title,
      "type": type,
      "status": status,
      "rating": rating,
      "progress": progress,
    };
  }

  // Map -> Object : 3lshan lama ne-read a document from Firestore.
  // "??" bet7ot default value lw el field missing (null safety).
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
