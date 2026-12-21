// tmdb_result.dart - ONE search result that comes from TMDB (a movie or a TV show).
// It is only used while the user is searching. When the user picks a result,
// we copy the useful parts (id, poster, year) into a MediaItem and save THAT.

class TmdbResult {
  final int id; // the TMDB id (example: 1396 = Breaking Bad)
  final String title;
  final String type; // "Movie" or "Series" (the same words MediaItem uses)
  final String posterPath; // "/abc.jpg", or "" if TMDB has no poster
  final String year; // "2008", or "" if TMDB has no date
  final String overview; // short story text (can be empty)

  const TmdbResult({
    required this.id,
    required this.title,
    required this.type,
    this.posterPath = "",
    this.year = "",
    this.overview = "",
  });

  // A value from the JSON is not always a String (it can be null), so we
  // check it first. Returns "" if it is not a String.
  static String _text(Object? value) {
    if (value is String) return value;
    return "";
  }

  // Map (one JSON object from TMDB) -> TmdbResult.
  // Returns null for the results we do NOT want, example: a "person"
  // (the search also finds actors) or a broken result without an id.
  //
  // Movies use the keys:   title + release_date
  // TV shows use the keys: name  + first_air_date
  static TmdbResult? fromJson(Map<String, dynamic> json) {
    String mediaType = _text(json["media_type"]);

    String type;
    String title;
    String date;
    if (mediaType == "movie") {
      type = "Movie";
      title = _text(json["title"]);
      date = _text(json["release_date"]);
    } else if (mediaType == "tv") {
      type = "Series";
      title = _text(json["name"]);
      date = _text(json["first_air_date"]);
    } else {
      return null; // person or something unknown
    }

    Object? rawId = json["id"];
    if (rawId is! int || title.isEmpty) return null;

    // "2008-01-20" -> "2008"
    String year = date.length >= 4 ? date.substring(0, 4) : "";

    return TmdbResult(
      id: rawId,
      title: title,
      type: type,
      posterPath: _text(json["poster_path"]),
      year: year,
      overview: _text(json["overview"]),
    );
  }
}
