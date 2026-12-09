import 'package:flutter/material.dart';

import '../models/movie_data.dart';

/// Horizontal category chips (All, Action, Romance ...).
/// The chip whose title == [selectedTitle] gets a green border.
class CategoriesSection extends StatelessWidget {
  const CategoriesSection({
    super.key,
    required this.categories,
    required this.onCategoryTap,
    this.selectedTitle = 'All',
  });

  final List<CategoryItem> categories;
  final ValueChanged<CategoryItem> onCategoryTap;
  final String selectedTitle;

  static const Color _green = Color(0xFF00D26A);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 54,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final cat = categories[index];
          final selected = cat.title == selectedTitle;

          return GestureDetector(
            onTap: () => onCategoryTap(cat),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: cat.gradientColors),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected ? _green : Colors.white.withOpacity(0.08),
                  width: selected ? 1.5 : 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(cat.icon,
                      size: 18, color: selected ? _green : Colors.white),
                  const SizedBox(width: 8),
                  Text(
                    cat.title,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}