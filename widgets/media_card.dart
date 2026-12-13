// media_card.dart - the card that shows ONE movie or series in the list.
import 'package:flutter/material.dart';
import '../models/media_item.dart';
import '../theme/app_theme.dart';
import 'star_rating.dart';

class MediaCard extends StatelessWidget {
  final MediaItem item;
  final VoidCallback onTap; // tap the card to edit
  final VoidCallback onDelete; // tap the trash icon to delete

  const MediaCard({
    super.key,
    required this.item,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    ColorScheme scheme = Theme.of(context).colorScheme;
    TextTheme text = Theme.of(context).textTheme;
    bool isSeries = item.type == "Series";

    // Text under the title: "Series · S2 E5" or just "Movie".
    String details = item.type;
    if (isSeries && item.progress != "") {
      details = "Series · ${item.progress}";
    }

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      clipBehavior: Clip.antiAlias, // keeps the tap effect inside the corners
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // Icon square (movie or series)
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  isSeries ? Icons.tv_rounded : Icons.movie_rounded,
                  color: scheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 14),

              // Title + details + status + stars
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(details, style: text.bodySmall),
                    const SizedBox(height: 8),
                    // Wrap moves the stars to a new line if there is no space.
                    Wrap(
                      spacing: 10,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _StatusBadge(status: item.status),
                        if (item.rating > 0)
                          StarRating(rating: item.rating, size: 16),
                      ],
                    ),
                  ],
                ),
              ),

              // Delete button
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded),
                color: scheme.onSurfaceVariant,
                onPressed: onDelete,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Small colored label: Watchlist / Watching / Watched.
class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    Color color = AppColors.statusColor(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
