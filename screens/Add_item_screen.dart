// add_item_screen.dart: screen el bet5alena ne-add or edit a movie / series.
// fieha: Form, TextFormField, validation, TextEditingController, setState, Navigator.pop (send data back).
/* 1.TextEditingController: 3lshan ne-read aw ne write el text field el bektebha el user 
2.TextFormField: el input beta3 el user, feha validation (w be2dar ye3esh gowa el form)
3.validation: be2aked ba2a en el 7agat el user da5alha sah, w lw la2, y2olo error message: input bad → return a String(message), 
 input good → return null
4.form: 3lshan ne3mel validation le kol el fields gowa el form mara wa7da(ben5aly el form deh unit wa7da),
 w lw kol el fields sah, ne-save el data.
 5. setState: 3lshan ne-update el UI, lw 7aga etghayarat (el user 3ml tap 3la button aw 7aga)
*/
import 'dart:async'; // Timer (the small delay before we search TMDB)
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';
import '../models/media_item.dart';
import '../models/tmdb_result.dart';
import '../services/tmdb_service.dart';
import '../widgets/app_logo.dart';
import '../widgets/option_button.dart';
import '../widgets/poster_image.dart';
import '../widgets/star_rating.dart';
import '../widgets/tmdb_suggestion_tile.dart';

// el screen mett8ayar 3ala 7asab lw el user 3ayez y-add item aw y-edit item, fa 3ashan keda el screen deh StatefulWidget.
class AddItemScreen extends StatefulWidget {
  final MediaItem? item; // null = add, not null = edit
  const AddItemScreen({super.key, this.item}); //The constructor, takes an optional item.

  @override
  State<AddItemScreen> createState() => _AddItemScreenState(); //bet-Connects el widget lel state class (where the real logic lives).
}
// el class el fieh el form 3lshan ya5odha ka unit wa7da ba3den hat3melha validation 
class _AddItemScreenState extends State<AddItemScreen> {
  final formKey = GlobalKey<FormState>();
  // Controllers le two text fields. They let us read/write the text inside those boxes.
  final titleCtrl = TextEditingController();
  final progressCtrl = TextEditingController();

// el default values
  String type = "Movie";
  String status = "Watchlist";
  int rating = 0;

  // ---- TMDB (search while typing the title) ----
  // The data of the TMDB title the user picked. It is saved with the item.
  int tmdbId = 0; // 0 = not linked
  String posterPath = "";
  String year = "";
  String linkedTitle = ""; // the title we got from TMDB (to detect changes)

  // The search itself.
  Timer? debounce; // waits a little after the last key
  int searchCounter = 0; // lets us ignore the answer of an OLD search
  List<TmdbResult> suggestions = [];
  bool searching = false;
  bool noResults = false;
  String? searchError;

  /*If editing (item exists): fill the fields with the old data.
If adding (item is null): use defaults.
?. = "only if item isn't null"; ?? = "otherwise use this default".*/

  @override
  void initState() {
    super.initState();
    titleCtrl.text = widget.item?.title ?? "";
    progressCtrl.text = widget.item?.progress ?? "";
    type = widget.item?.type ?? "Movie";
    status = widget.item?.status ?? "Watchlist";
    rating = widget.item?.rating ?? 0;

    // An item that was already linked to TMDB keeps its link and poster.
    tmdbId = widget.item?.tmdbId ?? 0;
    posterPath = widget.item?.posterPath ?? "";
    year = widget.item?.year ?? "";
    if (tmdbId != 0) linkedTitle = widget.item?.title ?? "";
  }

//dispose: 3lshan ne-free el memory el betet5azan feha el controllers lw el screen et-closed (lw el user 3mel back aw 7aga).
// lw ma3mlnash dispose, el controllers hayefdal fe memory w da hay2alel performance.
  @override
  void dispose() {
    debounce?.cancel(); // no search after the screen is closed
    titleCtrl.dispose();
    progressCtrl.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------- TMDB
  // Called on every change of the title text (only when the USER types).
  void onTitleChanged(String value) {
    String text = value.trim();

    debounce?.cancel();
    searchCounter++; // a search that is still running is old now: ignore it

    setState(() {
      // The user changed the title of a linked item: it may be another title
      // now, so we remove the link (and the poster of the old title).
      if (tmdbId != 0 && text.toLowerCase() != linkedTitle.toLowerCase()) {
        tmdbId = 0;
        posterPath = "";
        year = "";
        linkedTitle = "";
      }
      suggestions = [];
      searching = false;
      noResults = false;
      searchError = null;
    });

    // Search only if: there is a key, the text is long enough and the title
    // is not already linked.
    if (!TmdbService.isConfigured || text.length < 2 || tmdbId != 0) return;

    // Wait 400 ms after the last key: we do not call TMDB for every letter.
    debounce = Timer(const Duration(milliseconds: 400), () => runSearch(text));
  }

  Future<void> runSearch(String text) async {
    int myNumber = ++searchCounter; // the number of THIS search
    setState(() {
      searching = true;
      searchError = null;
    });

    try {
      List<TmdbResult> found = await TmdbService.search(text);
      // The screen was closed, or the user typed again: this answer is old.
      if (!mounted || myNumber != searchCounter) return;
      setState(() {
        suggestions = found;
        noResults = found.isEmpty;
        searching = false;
      });
    } on TmdbException catch (e) {
      if (!mounted || myNumber != searchCounter) return;
      setState(() {
        searchError = e.message;
        searching = false;
      });
    } catch (_) {
      if (!mounted || myNumber != searchCounter) return;
      setState(() {
        searchError = "Something went wrong while searching.";
        searching = false;
      });
    }
  }

  // The user tapped a suggestion: fill the form with it.
  void pickSuggestion(TmdbResult result) {
    FocusScope.of(context).unfocus(); // close the keyboard
    debounce?.cancel();
    searchCounter++;

    setState(() {
      titleCtrl.text = result.title;
      type = result.type; // TMDB knows if it is a movie or a series
      tmdbId = result.id;
      posterPath = result.posterPath;
      year = result.year;
      linkedTitle = result.title;

      suggestions = [];
      searching = false;
      noResults = false;
      searchError = null;
    });
  }

  // The "x" on the linked box: keep the text, forget the TMDB data.
  void unlinkTmdb() {
    setState(() {
      tmdbId = 0;
      posterPath = "";
      year = "";
      linkedTitle = "";
    });
  }

  // Everything that appears UNDER the title field: the "linked to TMDB" box,
  // the search progress, an error and the list of suggestions.
  List<Widget> tmdbWidgets() {
    ColorScheme scheme = Theme.of(context).colorScheme;
    TextTheme text = Theme.of(context).textTheme;
    List<Widget> widgets = [];

    // 1. The title is linked to TMDB: show its poster, with an "x" to unlink.
    // (Material is needed so the tap effect of the button is visible.)
    if (tmdbId != 0) {
      String label = year == "" ? linkedTitle : "$linkedTitle ($year)";
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Material(
            color: scheme.surfaceContainer,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  PosterImage(
                    posterPath: posterPath,
                    width: 36,
                    height: 54,
                    size: "w92",
                    fallbackIcon:
                        type == "Series" ? Icons.tv_rounded : Icons.movie_rounded,
                    fallbackColor: scheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Linked to TMDB", style: text.bodySmall),
                        Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleMedium,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    tooltip: "Remove the TMDB link",
                    onPressed: unlinkTmdb,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    // 2. No key: the search is off. Only developers see this hint.
    if (!TmdbService.isConfigured) {
      if (kDebugMode) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              "TMDB search is off.",
              style: text.bodySmall,
            ),
          ),
        );
      }
      return widgets;
    }

    // 3. Searching...
    if (searching) {
      widgets.add(const Padding(
        padding: EdgeInsets.only(top: 8),
        child: LinearProgressIndicator(minHeight: 2),
      ));
    }

    // 4. An error (no internet, wrong key ...). The user can still type by hand.
    String? error = searchError;
    if (error != null) {
      widgets.add(Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          error,
          style: text.bodySmall?.copyWith(color: scheme.error),
        ),
      ));
    }

    // 5. The suggestions.
    if (suggestions.isNotEmpty) {
      List<Widget> rows = [];
      for (TmdbResult result in suggestions) {
        rows.add(TmdbSuggestionTile(
          result: result,
          onTap: () => pickSuggestion(result),
        ));
      }
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Material(
            color: scheme.surfaceContainer,
            borderRadius: BorderRadius.circular(14),
            clipBehavior: Clip.antiAlias,
            child: Column(children: rows),
          ),
        ),
      );
    }

    // 6. Nothing found.
    if (noResults) {
      widgets.add(Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          "No match on TMDB. You can still save it with your own title.",
          style: text.bodySmall,
        ),
      ));
    }

    return widgets;
  }

  // a3mel save le kol el data el user da5alha w a3melha validation, w ba3den return the new MediaItem lel screen el ablha
  void save() {
    if (!formKey.currentState!.validate()) return;

// create a new MediaItem object with the data from the form fields.
// w lw el status = "Watchlist", el rating yeb2a 0 automatically, w yeshel el spaces w lw movie yekon empty text fel progress
    MediaItem newItem = MediaItem(
      title: titleCtrl.text.trim(),
      type: type,
      status: status,
      rating: status == "Watchlist" ? 0 : rating,
      progress: type == "Series" ? progressCtrl.text.trim() : "",
      // "" / 0 when the title was typed by hand (no TMDB link).
      tmdbId: tmdbId,
      posterPath: posterPath,
      year: year,
    );

    Navigator.pop(context, newItem);
  }

  // A small label above a group of buttons (section title).
  Widget label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: Theme.of(context).textTheme.bodySmall),
      );

  // One choice button that shares the row with the others.
  Widget choice(String text, bool selected, VoidCallback onTap) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: OptionButton(label: text, selected: selected, onTap: onTap),
        ),
      );

  @override
  Widget build(BuildContext context) {
    bool isEditing = widget.item != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? "Edit title" : "Add a title"),
        // Tap the logo = go back to the main screen.
        actions: const [LogoButton(size: 34, showName: false), SizedBox(width: 12)],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title
              TextFormField(
                controller: titleCtrl,
                textCapitalization: TextCapitalization.words,
                onChanged: onTitleChanged, // search TMDB while the user types
                decoration: const InputDecoration(
                  labelText: "Title (e.g. Breaking Bad)",
                  prefixIcon: Icon(Icons.title_rounded),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return "Please enter a title";
                  }
                  return null;
                },
              ),
              // TMDB: linked poster, progress, errors and the suggestions.
              ...tmdbWidgets(),
              const SizedBox(height: 24),

              // Type
              label("Type"),
              Row(
                children: [
                  choice("Movie", type == "Movie",
                      () => setState(() => type = "Movie")),
                  choice("Series", type == "Series",
                      () => setState(() => type = "Series")),
                ],
              ),
              const SizedBox(height: 24),

              // Status
              label("Status"),
              Row(
                children: [
                  choice("Watchlist", status == "Watchlist",
                      () => setState(() => status = "Watchlist")),
                  choice("Watching", status == "Watching",
                      () => setState(() => status = "Watching")),
                  choice("Watched", status == "Watched",
                      () => setState(() => status = "Watched")),
                ],
              ),

              // Only for series: where did the user stop?
              if (type == "Series") ...[
                const SizedBox(height: 24),
                TextFormField(
                  controller: progressCtrl,
                  decoration: const InputDecoration(
                    labelText: "Where did you stop? (e.g. S2 E5)",
                    prefixIcon: Icon(Icons.bookmark_outline_rounded),
                  ),
                ),
              ],

              // Stars (hidden for the watchlist)
              if (status != "Watchlist") ...[
                const SizedBox(height: 24),
                label("Your rating"),
                Center(
                  child: StarRating(
                    rating: rating,
                    size: 40,
                    // Tapping the same star again clears the rating.
                    onChanged: (value) {
                      setState(() {
                        rating = (rating == value) ? 0 : value;
                      });
                    },
                  ),
                ),
              ],
              const SizedBox(height: 32),

              // Save button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: save,
                  child: Text(isEditing ? "Save changes" : "Add to library"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
