// home_screen.dart - the main screen with the user's list.
// The list now comes from Cloud Firestore (realtime with .snapshots()).
// Lectures: StreamBuilder, async / await, try / catch, ListView.builder,
// Navigator.push (and getting data back), Theme.of(context).
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/media_item.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_logo.dart';
import '../widgets/media_card.dart';
import '../widgets/option_button.dart';
import '../widgets/stat_card.dart';
import 'add_item_screen.dart';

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

  Future<void> deleteItem(MediaItem item) async {
    try {
      await FirestoreService.deleteItem(item.id);
    } catch (e) {
      if (!mounted) return;
      showMessage("Could not delete: $e");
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

    // Apply the search + the filter with a loop.
    List<MediaItem> visible = [];
    for (MediaItem item in items) {
      bool matchesSearch =
          item.title.toLowerCase().contains(query.trim().toLowerCase());
      bool matchesFilter = filter == "All" || item.status == filter;
      if (matchesSearch && matchesFilter) visible.add(item);
    }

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
                  color: AppColors.watchlist,
                  icon: Icons.bookmark_add_outlined,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatCard(
                  label: "Watching",
                  count: countStatus(items, "Watching"),
                  color: AppColors.watching,
                  icon: Icons.play_circle_outline_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatCard(
                  label: "Watched",
                  count: countStatus(items, "Watched"),
                  color: AppColors.watched,
                  icon: Icons.check_circle_outline_rounded,
                ),
              ),
            ],
          ),
        ),

        // 2. Search bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: TextField(
            onChanged: (value) => setState(() => query = value),
            decoration: const InputDecoration(
              hintText: "Search your titles...",
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
        ),

        // 3. Filter buttons (scroll sideways on small screens)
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

        // 4. The list (or a message if it is empty)
        Expanded(
          child: visible.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.video_library_outlined,
                          size: 64, color: scheme.outline),
                      const SizedBox(height: 12),
                      Text("Nothing here yet", style: text.titleMedium),
                      const SizedBox(height: 4),
                      Text("Tap \"Add title\" to start.", style: text.bodySmall),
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
        title: const Row(
          children: [
            AppLogo(size: 36),
            SizedBox(width: 12),
            Text(AppBranding.appName),
          ],
        ),
        actions: [
          IconButton(
            tooltip: "Log out",
            icon: const Icon(Icons.logout_rounded),
            // signOut makes AuthGate show the login screen by itself.
            onPressed: () => AuthService.signOut(),
          ),
        ],
      ),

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
