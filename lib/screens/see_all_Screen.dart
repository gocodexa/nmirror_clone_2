import 'package:flutter/material.dart';

import '../ads/native_ad_widget.dart';
import '../models/model_movie.dart';

class SeeAllScreen extends StatelessWidget {
  const SeeAllScreen({
    super.key,
    required this.title,
    required this.items,
    required this.tileBuilder,
  });

  final String title;
  final List<Hitv> items;
  final Widget Function(Hitv item) tileBuilder;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF111216),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111216),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          '$title (${items.length})',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: items.isEmpty
          ? const Center(
              child: Text(
                'No data found',
                style: TextStyle(color: Color(0xFF8E8E93), fontSize: 15),
              ),
            )
          : CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                const SliverToBoxAdapter(
                  child: NativeAdWidget(
                    cacheKey: 'see_all_native_ad',
                    forceDark: true,
                    padding: EdgeInsets.fromLTRB(16, 4, 16, 12),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 14,
                      childAspectRatio: 0.48,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (_, i) => tileBuilder(items[i]),
                      childCount: items.length,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}