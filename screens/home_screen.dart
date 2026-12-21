// home_screen.dart - the main screen with the user's list.
// The list now comes from Cloud Firestore (realtime with .snapshots()).
// Lectures: StreamBuilder, async / await, try / catch, ListView.builder,
// Navigator.push (and getting data back), Theme.of(context).
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import '../models/media_item.dart';
import '../models/sort_option.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_footer.dart';
import '../widgets/app_logo.dart';
import '../widgets/media_card.dart';
import '../widgets/option_button.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/stat_card.dart';
import 'add_item_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // The live stream of documents from Firestore.
  // We create it ONCE here, so it is not restarted on every setState.
  late final Stream<QuerySnapshot<Map<String, dynamic>>> itemsStream;

  String query = ""; // text in the search bar
  String filter = "All"; // All, Watchlist, Watching or Watched
  SortOption sortBy = SortOption.newest; // how the list is ordered

  @override
  void initState() {
    super.initState();
    itemsStream = FirestoreService.itemsStream();
  }

  // Show a short message at the bottom of the screen.
  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // Open the add/edit screen. item == null means "add a new one".
  Future<void> openEditor([MediaItem? item]) async {
    // push opens the screen, await waits for pop to bring the data back.
    MediaItem? result = await Navigator.push<MediaItem>(
      context,
      MaterialPageRoute(builder: (context) => AddItemScreen(item: item)),
    );
    if (result == null) return; // the user pressed back

    // Save in Firestore. We do not need setState: the stream updates the list.
    try {
      if (item == null) {
        await FirestoreService.addItem(result);
      } else {
        await FirestoreService.updateItem(item.id, result);
      }
    } catch (e) {
      if (!mounted) return;
      showMessage("Could not save: $e");
    }
  }

  // Open the profile screen (edit username / email, reset password, delete account).
  void openProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ProfileScreen()),
    );
  }

  // Delete right away, then offer "Undo" for a few seconds. This is faster
  // than asking "are you sure?" every time, and a wrong tap costs nothing.
  Future<void> deleteItem(MediaItem item) async {
    // Keep the messenger now: we use it after the await.
    ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      await FirestoreService.deleteItem(item.id);
    } catch (e) {
      if (!mounted) return;
      showMessage("Could not delete: $e");
      return;
    }

    // Remove an older message first, so the messages do not queue up.
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text("\"${item.title}\" deleted"),
        duration: const Duration(seconds: 6),
        action: SnackBarAction(
          label: "Undo",
          onPressed: () => undoDelete(item),
        ),
      ),
    );
  }

  // Puts the deleted item back (same id, same createdAt = same place).
  Future<void> undoDelete(MediaItem item) async {
    try {
      await FirestoreService.restoreItem(item);
    } catch (e) {
      if (!mounted) return;
      showMessage("Could not restore: $e");
    }
  }

  // How many items have this status?
  int countStatus(List<MediaItem> items, String status) {
    int count = 0;
    for (MediaItem item in items) {
      if (item.status == status) count++;
    }
    return count;
  }

  // A filter button (All / Watchlist / Watching / Watched).
  Widget filterButton(String name) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: OptionButton(
        label: name,
        selected: filter == name,
        onTap: () => setState(() => filter = name),
      ),
    );
  }

  // The whole screen content, built from the list we got from Firestore.
  Widget buildBody(List<MediaItem> items) {
    ColorScheme scheme = Theme.of(context).colorScheme;
    TextTheme text = Theme.of(context).textTheme;
    Brightness brightness = Theme.of(context).brightness;

    // Apply the search + the filter with a loop...
    List<MediaItem> matches = [];
    for (MediaItem item in items) {
      bool matchesSearch =
          item.title.toLowerCase().contains(query.trim().toLowerCase());
      bool matchesFilter = filter == "All" || item.status == filter;
      if (matchesSearch && matchesFilter) matches.add(item);
    }
    // ...then the sorting.
    List<MediaItem> visible = SortOption.sort(matches, sortBy);

    return Column(
      children: [
        // 1. Counters
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(
            children: [
              Expanded(
                child: StatCard(
                  label: "Watchlist",
                  count: countStatus(items, "Watchlist"),
                  color: AppColors.statusColor("Watchlist", brightness),
                  icon: Icons.bookmark_add_outlined,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatCard(
                  label: "Watching",
                  count: countStatus(items, "Watching"),
                  color: AppColors.statusColor("Watching", brightness),
                  icon: Icons.play_circle_outline_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatCard(
                  label: "Watched",
                  count: countStatus(items, "Watched"),
                  color: AppColors.statusColor("Watched", brightness),
                  icon: Icons.check_circle_outline_rounded,
                ),
              ),
            ],
          ),
        ),

        // 2. Title of the list + how many titles
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
          child: Row(
            children: [
              Text("My collection", style: text.titleLarge),
              const Spacer(),
              Text(items.length == 1 ? "1 title" : "${items.length} titles",
                  style: text.bodySmall),
              // Sort menu: the current choice is highlighted.
              PopupMenuButton<SortOption>(
                tooltip: "Sort: ${sortBy.label}",
                icon: const Icon(Icons.sort_rounded),
                initialValue: sortBy,
                onSelected: (value) => setState(() => sortBy = value),
                itemBuilder: (context) => [
                  for (SortOption option in SortOption.values)
                    PopupMenuItem<SortOption>(
                      value: option,
                      child: Text(option.label),
                    ),
                ],
              ),
            ],
          ),
        ),

        // 3. Search bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: TextField(
            onChanged: (value) => setState(() => query = value),
            decoration: const InputDecoration(
              hintText: "Search your titles...",
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
        ),

        // 4. Filter buttons (scroll sideways on small screens)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              filterButton("All"),
              filterButton("Watchlist"),
              filterButton("Watching"),
              filterButton("Watched"),
            ],
          ),
        ),

        // 5. The list (or a message if it is empty)
        Expanded(
          child: visible.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 110,
                        height: 110,
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer.withValues(alpha: 0.3),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.video_library_outlined,
                            size: 52, color: scheme.primary),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        items.isEmpty ? "Nothing here yet" : "No matches",
                        style: text.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        items.isEmpty
                            ? "Tap \"Add title\" to start."
                            : "Try a different search or filter.",
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 90),
                  itemCount: visible.length,
                  itemBuilder: (context, index) {
                    MediaItem item = visible[index];
                    return MediaCard(
                      item: item,
                      onTap: () => openEditor(item),
                      onDelete: () => deleteItem(item),
                    );
                  },
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        // Tap the logo = go back to the main screen.
        title: const LogoButton(),
        actions: [
          // The round avatar opens the profile. Log out is inside the profile.
          ProfileAvatarButton(onTap: openProfile),
        ],
      ),

      bottomNavigationBar: const AppFooter(),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openEditor(),
        icon: const Icon(Icons.add_rounded),
        label: const Text("Add title"),
      ),

      // StreamBuilder rebuilds the screen every time Firestore sends new data.
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: itemsStream,
        builder: (context, snapshot) {
          // An error (example: the security rules are not published yet).
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  "Something went wrong.\n${snapshot.error}",
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          // Still loading the first data.
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          // Convert every document to a MediaItem object.
          List<MediaItem> items = [];
          for (var doc in snapshot.data!.docs) {
            items.add(MediaItem.fromMap(doc.id, doc.data()));
          }

          return buildBody(items);
        },
      ),
    );
  }
}
