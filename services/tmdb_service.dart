// tmdb_service.dart - everything about TMDB (The Movie Database, themoviedb.org).
//
// We only use ONE endpoint: search/multi. It searches movies AND TV shows
// together, and every result says its "media_type" (movie, tv or person).
//
// THE API KEY is NOT written in the code (the code is saved in git, and a key
// written in it would be public). We give it to the app when we start it:
//
//   flutter run --dart-define-from-file=env.json
//
// where env.json (not saved in git) contains:  { "TMDB_API_KEY": "your key" }
// See README.md > "TMDB setup".
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/tmdb_result.dart';

// An error with a message that is safe to show to the user.
class TmdbException implements Exception {
  final String message;
  const TmdbException(this.message);

  @override
  String toString() => message;
}

class TmdbService {
  // String.fromEnvironment reads the value given with --dart-define.
  // It is "" when nobody gave it. (Not final: the tests change it.)
  static String apiKey = const String.fromEnvironment("TMDB_API_KEY");

  // The tests replace this with a fake client, so they need no internet.
  static http.Client client = http.Client();

  static const String _host = "api.themoviedb.org";
  static const String _imageBase = "https://image.tmdb.org/t/p/";
  static const int maxResults = 6; // how many suggestions we show

  // false = no key was given, so the search is turned off (manual typing
  // still works).
  static bool get isConfigured => apiKey.trim().isNotEmpty;

  // "/abc.jpg" -> "https://image.tmdb.org/t/p/w154/abc.jpg"
  // Returns null if there is no poster. Sizes: w92, w154, w185, w342 ...
  static String? posterUrl(String posterPath, {String size = "w154"}) {
    if (posterPath.isEmpty) return null;
    return "$_imageBase$size$posterPath";
  }

  // Search movies + series by text. Throws a TmdbException if something fails.
  static Future<List<TmdbResult>> search(String query) async {
    String text = query.trim();
    if (text.isEmpty) return [];
    if (!isConfigured) {
      throw const TmdbException(
          "TMDB key is missing. See \"TMDB setup\" in the README.");
    }

    String key = apiKey.trim();

    // TMDB gives you two kinds of keys. The long "API Read Access Token"
    // (starts with "eyJ") goes in a header. The short "API Key" (32 letters)
    // goes in the URL. We accept both.
    bool isToken = key.startsWith("eyJ");

    Map<String, String> params = {
      "query": text,
      "include_adult": "false",
      "language": "en-US",
      "page": "1",
    };
    if (!isToken) params["api_key"] = key;

    Map<String, String> headers = {"Accept": "application/json"};
    if (isToken) headers["Authorization"] = "Bearer $key";

    Uri uri = Uri.https(_host, "/3/search/multi", params);

    http.Response response;
    try {
      response = await client
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      // No internet, a timeout, a blocked request ...
      throw const TmdbException(
          "Could not reach TMDB. Check your internet connection.");
    }

    if (response.statusCode == 401) {
      throw const TmdbException("TMDB rejected the API key. Check env.json.");
    }
    if (response.statusCode == 429) {
      throw const TmdbException("Too many searches. Wait a moment and retry.");
    }
    if (response.statusCode != 200) {
      throw TmdbException("TMDB error (${response.statusCode}).");
    }

    try {
      return parseResults(jsonDecode(response.body));
    } catch (_) {
      throw const TmdbException("TMDB sent an answer we could not read.");
    }
  }

  // The JSON of the answer looks like:
  //   { "page": 1, "results": [ {movie}, {tv}, {person}, ... ] }
  // We keep only the movies and the TV shows (max 6).
  static List<TmdbResult> parseResults(Object? data) {
    List<TmdbResult> found = [];
    if (data is! Map<String, dynamic>) return found;

    Object? list = data["results"];
    if (list is! List) return found;

    for (Object? entry in list) {
      if (entry is! Map<String, dynamic>) continue;

      TmdbResult? result = TmdbResult.fromJson(entry);
      if (result == null) continue;

      found.add(result);
      if (found.length == maxResults) break;
    }
    return found;
  }
}
