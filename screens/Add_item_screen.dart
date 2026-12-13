// add_item_screen.dart - screen used to add or edit a movie / series.
// Lectures: Form, TextFormField, validation, TextEditingController,
// setState, Navigator.pop (send data back).
import 'package:flutter/material.dart';
import '../models/media_item.dart';
import '../widgets/option_button.dart';
import '../widgets/star_rating.dart';

class AddItemScreen extends StatefulWidget {
  final MediaItem? item; // null = add, not null = edit
  const AddItemScreen({super.key, this.item});

  @override
  State<AddItemScreen> createState() => _AddItemScreenState();
}

class _AddItemScreenState extends State<AddItemScreen> {
  final formKey = GlobalKey<FormState>();
  final titleCtrl = TextEditingController();
  final progressCtrl = TextEditingController();

  String type = "Movie";
  String status = "Watchlist";
  int rating = 0;

  // When editing, fill the form with the old data ("??" = default value).
  @override
  void initState() {
    super.initState();
    titleCtrl.text = widget.item?.title ?? "";
    progressCtrl.text = widget.item?.progress ?? "";
    type = widget.item?.type ?? "Movie";
    status = widget.item?.status ?? "Watchlist";
    rating = widget.item?.rating ?? 0;
  }

  @override
  void dispose() {
    titleCtrl.dispose();
    progressCtrl.dispose();
    super.dispose();
  }

  // Create the item and send it back to the home screen.
  void save() {
    if (!formKey.currentState!.validate()) return;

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
      appBar: AppBar(title: Text(isEditing ? "Edit title" : "Add a title")),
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
