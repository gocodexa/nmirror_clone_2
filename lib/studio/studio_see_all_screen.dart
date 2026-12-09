import 'package:flutter/material.dart';

import '../ads/banner_ad_widget.dart';
import '../ads/native_ad_widget.dart';
import 'studio_model.dart';
import 'studio_screen.dart' show CachedNetworkImageWidget;

// =============================================================
// SEE ALL
// Shows every item of a section, switchable between a
// vertical grid layout and a horizontal row-list layout.
// =============================================================

class StudioSeeAllScreen extends StatefulWidget {
  final String title;
  final List<StudioContent> items;
  final void Function(StudioContent content) onTap;

  const StudioSeeAllScreen({
    super.key,
    required this.title,
    required this.items,
    required this.onTap,
  });

  @override
  State<StudioSeeAllScreen> createState() => _StudioSeeAllScreenState();
}

class _StudioSeeAllScreenState extends State<StudioSeeAllScreen> {
  static const Color bg = Color(0xFF08090D);

  bool _isGrid = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,

      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,

        iconTheme: const IconThemeData(color: Colors.white),

        title: Text(
          widget.title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),

        actions: [
          IconButton(
            tooltip: _isGrid ? 'Switch to list view' : 'Switch to grid view',

            icon: Icon(
              _isGrid ? Icons.view_list_rounded : Icons.grid_view_rounded,
              color: Colors.white,
            ),

            onPressed: () {
              setState(() {
                _isGrid = !_isGrid;
              });
            },
          ),
        ],
      ),

      body: Column(
        children: [
          Expanded(
            child: widget.items.isEmpty
                ? const Center(
                    child: Text(
                      'No watched content yet',
                      style: TextStyle(color: Colors.white70),
                    ),
                  )
                : (_isGrid ? _buildGrid() : _buildList()),
          ),

          // Banner ad at the bottom of the screen.
          const BannerAdWidget(),
        ],
      ),
    );
  }

  // =========================================================
  // VERTICAL GRID LAYOUT
  // 3 posters per row, with a native ad row every couple of
  // rows — a plain lazy ListView of Rows (not GridView), so a
  // full-width ad can sit between grid rows while everything
  // still builds/disposes lazily as the list scrolls.
  // =========================================================

  static const int _postersPerRow = 3;
  static const int _nativeAdEveryRows = 2;

  Widget _buildGrid() {
    final int rowCount = (widget.items.length / _postersPerRow).ceil();

    // Each slot is either a grid-row index, or null for a native ad row.
    final List<int?> slots = [];
    for (int row = 0; row < rowCount; row++) {
      slots.add(row);
      if ((row + 1) % _nativeAdEveryRows == 0 && row != rowCount - 1) {
        slots.add(null);
      }
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),

      itemCount: slots.length,

      itemBuilder: (context, index) {
        final int? rowIndex = slots[index];

        if (rowIndex == null) {
          return const Padding(
            padding: EdgeInsets.only(bottom: 18),
            child: NativeAdWidget(forceDark: true),
          );
        }

        return Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: _gridRow(rowIndex),
        );
      },
    );
  }

  Widget _gridRow(int rowIndex) {
    final int start = rowIndex * _postersPerRow;
    final int end = (start + _postersPerRow < widget.items.length)
        ? start + _postersPerRow
        : widget.items.length;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        for (int i = start; i < end; i++) ...[
          if (i != start) const SizedBox(width: 12),
          Expanded(
            child: AspectRatio(
              aspectRatio: 1 / 1.75,
              child: _gridCard(widget.items[i]),
            ),
          ),
        ],

        // Pads an incomplete last row so the cards keep their width.
        for (int i = end; i < start + _postersPerRow; i++) ...[
          const SizedBox(width: 12),
          const Expanded(child: SizedBox.shrink()),
        ],
      ],
    );
  }

  Widget _gridCard(StudioContent content) {
    return GestureDetector(
      onTap: () => widget.onTap(content),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),

              child: CachedNetworkImageWidget(
                imageUrl: content.poster,
                fit: BoxFit.cover,
              ),
            ),
          ),

          const SizedBox(height: 6),

          Text(
            content.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,

            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // HORIZONTAL ROW LAYOUT
  // A native ad row every few items, same spacing as the rows.
  // =========================================================

  static const int _nativeAdEveryItems = 6;

  Widget _buildList() {
    // Each slot is either an item index, or null for a native ad row.
    final List<int?> slots = [];
    for (int i = 0; i < widget.items.length; i++) {
      slots.add(i);
      if ((i + 1) % _nativeAdEveryItems == 0 && i != widget.items.length - 1) {
        slots.add(null);
      }
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),

      itemCount: slots.length,

      itemBuilder: (context, index) {
        final int? itemIndex = slots[index];

        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: itemIndex == null
              ? const NativeAdWidget(forceDark: true)
              : _listRow(widget.items[itemIndex]),
        );
      },
    );
  }

  Widget _listRow(StudioContent content) {
    return GestureDetector(
      onTap: () => widget.onTap(content),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),

            child: SizedBox(
              width: 110,
              height: 150,

              child: CachedNetworkImageWidget(
                imageUrl: content.poster,
                fit: BoxFit.cover,
              ),
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  content.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,

                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                if (content.genre != null && content.genre!.isNotEmpty) ...[
                  const SizedBox(height: 6),

                  Text(
                    content.genre!,
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ],

                if (content.views.isNotEmpty) ...[
                  const SizedBox(height: 6),

                  Text(
                    '${content.views} views',
                    style: const TextStyle(color: Colors.white38, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
