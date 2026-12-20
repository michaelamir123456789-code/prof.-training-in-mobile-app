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
import 'package:flutter/material.dart';
import '../models/media_item.dart';
import '../widgets/app_logo.dart';
import '../widgets/option_button.dart';
import '../widgets/star_rating.dart';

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
  }

//dispose: 3lshan ne-free el memory el betet5azan feha el controllers lw el screen et-closed (lw el user 3mel back aw 7aga).
// lw ma3mlnash dispose, el controllers hayefdal fe memory w da hay2alel performance.
  @override
  void dispose() {
    titleCtrl.dispose();
    progressCtrl.dispose();
    super.dispose();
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
    TextTheme text = Theme.of(context).textTheme;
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
