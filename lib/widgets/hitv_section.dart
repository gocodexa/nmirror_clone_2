import 'package:flutter/material.dart';
import '../models/model_movie.dart';
import 'hitv_poster_card.dart';

/// A horizontal-scroll section of [Hitv] items with a section header.
class HitvSection extends StatelessWidget {
  final String title;
  final String? emoji;
  final List<Hitv> items;
  final VoidCallback? onSeeAll;
  final ValueChanged<Hitv>? onItemTap;

  const HitvSection({
    super.key,
    required this.title,
    this.emoji,
    required this.items,
    this.onSeeAll,
    this.onItemTap,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section header
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  emoji != null ? '$emoji  $title' : title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              if (onSeeAll != null)
                OutlinedButton(
                  onPressed: onSeeAll,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF00D26A),
                    side: const BorderSide(color: Color(0xFF00D26A)),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                    minimumSize: const Size(0, 30),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: const Text(
                    'See All',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
        ),

        // Horizontal poster scroll
        SizedBox(
          height: 224,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final hitv = items[index];
              return HitvPosterCard(
                hitv: hitv,
                onTap: () => onItemTap?.call(hitv),
              );
            },
          ),
        ),
      ],
    );
  }
}

