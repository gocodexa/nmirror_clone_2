import 'package:flutter/material.dart';

import '../ads/native_ad_widget.dart';

/// Inserts a native ad first and then after every [every] items.
///
/// Each ad gets its OWN cacheKey ("<prefix>_0", "<prefix>_1", ...), so when
/// one ad scrolls out at the top, the next one is a different, freshly
/// loaded ad that comes up from the bottom. NativeAdWidget only requests
/// an ad when its slot gets close to the screen, so adding many slots is
/// cheap.
///
/// Usage (NovelHub, any ListView / SliverList children):
///
///   children: withNativeAds(
///     items: myRowWidgets,
///     prefix: 'novel_feed_ad',
///     every: 2,
///   ),
List<Widget> withNativeAds({
  required List<Widget> items,
  required String prefix,
  int every = 2,
  bool startWithAd = true,
  EdgeInsetsGeometry padding = const EdgeInsets.fromLTRB(16, 12, 16, 0),
}) {
  final out = <Widget>[];
  var adIndex = 0;

  Widget ad() => NativeAdWidget(
    key: ValueKey('${prefix}_$adIndex'),
    cacheKey: '${prefix}_${adIndex++}',
    forceDark: true,
    padding: padding,
  );

  if (startWithAd && items.isNotEmpty) out.add(ad());

  for (var i = 0; i < items.length; i++) {
    out.add(items[i]);
    final isLast = i == items.length - 1;
    if ((i + 1) % every == 0 && !isLast) out.add(ad());
  }

  return out;
}

/// GRID version: returns slivers for a CustomScrollView.
/// The items are split into chunks (SliverGrid), with a full-width native
/// ad between the chunks (and one at the top).
///
/// Usage (NovelHub poster grid):
///
///   CustomScrollView(
///     slivers: gridSliversWithAds<Hitv>(
///       items: hitvList,
///       itemBuilder: (context, h) => MyPosterTile(hitv: h),
///       gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
///         crossAxisCount: 3,
///         crossAxisSpacing: 10,
///         mainAxisSpacing: 14,
///         childAspectRatio: 0.48,
///       ),
///       prefix: 'novel_feed_ad',
///       itemsPerChunk: 6, // 2 rows of 3, then an ad
///     ),
///   )
List<Widget> gridSliversWithAds<T>({
  required List<T> items,
  required Widget Function(BuildContext context, T item) itemBuilder,
  required SliverGridDelegate gridDelegate,
  required String prefix,
  int itemsPerChunk = 6,
  bool startWithAd = true,
  EdgeInsetsGeometry gridPadding = const EdgeInsets.symmetric(horizontal: 16),
  EdgeInsetsGeometry adPadding = const EdgeInsets.fromLTRB(16, 12, 16, 12),
}) {
  final slivers = <Widget>[];
  var adIndex = 0;

  Widget ad() {
    final i = adIndex++;
    return SliverToBoxAdapter(
      child: NativeAdWidget(
        key: ValueKey('${prefix}_$i'),
        cacheKey: '${prefix}_$i',
        forceDark: true,
        padding: adPadding,
      ),
    );
  }

  if (startWithAd && items.isNotEmpty) slivers.add(ad());

  for (var start = 0; start < items.length; start += itemsPerChunk) {
    final end = (start + itemsPerChunk < items.length)
        ? start + itemsPerChunk
        : items.length;
    final chunk = items.sublist(start, end);

    slivers.add(
      SliverPadding(
        padding: gridPadding,
        sliver: SliverGrid(
          gridDelegate: gridDelegate,
          delegate: SliverChildBuilderDelegate(
                (context, i) => itemBuilder(context, chunk[i]),
            childCount: chunk.length,
          ),
        ),
      ),
    );

    if (end < items.length) slivers.add(ad());
  }

  return slivers;
}