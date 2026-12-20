// star_rating.dart - a row of 5 stars.
// If onChanged is given the stars can be tapped, otherwise read-only.
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class StarRating extends StatelessWidget {
  final int rating; // 0 to 5
  final double size;
  final ValueChanged<int>? onChanged;

  const StarRating({
    super.key,
    required this.rating,
    this.size = 18,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    Color emptyColor = Theme.of(context).colorScheme.outline;
    List<Widget> stars = [];

    for (int i = 1; i <= 5; i++) {
      bool filled = i <= rating;
      Icon star = Icon(
        filled ? Icons.star_rounded : Icons.star_outline_rounded,
        size: size,
        color: filled ? AppColors.star : emptyColor,
      );

      if (onChanged == null) {
        stars.add(star); // read-only
      } else {
        stars.add(
          GestureDetector(
            onTap: () => onChanged!(i),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: star,
            ),
          ),
        );
      }
    }

    return Row(mainAxisSize: MainAxisSize.min, children: stars);
  }
}
