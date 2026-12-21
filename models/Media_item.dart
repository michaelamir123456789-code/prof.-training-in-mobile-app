// media_item.dart da el file el model (blueprint) 3lshan el data el han3melha save fel Firestore.
// One MediaItem = one movie or one series in the user's list.
// el object momken yet7awel le Map (key-value pairs) 3lshan yet3mel save fel Firestore.

import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

class MediaItem {
  String id; // el Firestore document id ("" for a new item)
  String title;
  String type; // "Movie" wala "Series"
  String status; // "Watchlist", "Watching" or "Watched"
  int rating; // 0 = no rating, 1 to 5 = stars
  String progress; // example: "S2 E5" (only for series)

  // When the item was created (null for a new item that is not saved yet).
  // We keep it so "Undo delete" can put the item back in the same place.
  DateTime? createdAt;

  // The 3 fields below come from TMDB. They are optional: an item that the
  // user typed by hand (or an old item) simply has the defaults.
  int tmdbId; // 0 = not linked to TMDB
  String posterPath; // example: "/abc.jpg" ("" = no poster)
  String year; // example: "2008" ("" = unknown)

// constructor: 3lshan ne3mel object men el class da, lazm n3ml constructor.
  MediaItem({
    this.id = "",
    required this.title,
    required this.type,
    required this.status,
    this.rating = 0,
    this.progress = "",
    this.createdAt,
    this.tmdbId = 0,
    this.posterPath = "",
    this.year = "",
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
      "tmdbId": tmdbId,
      "posterPath": posterPath,
      "year": year,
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
      // Right after a save, the server has not filled the time yet (null).
      createdAt: map["createdAt"] is Timestamp
          ? (map["createdAt"] as Timestamp).toDate()
          : null,

      tmdbId: map["tmdbId"] ?? 0,
      posterPath: map["posterPath"] ?? "",
      year: map["year"] ?? "",
    );
  }
}
