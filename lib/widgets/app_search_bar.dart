import 'package:flutter/material.dart';

class AppSearchBar extends StatelessWidget {
  final TextEditingController? controller;
  final ValueChanged<String>? onSearch;
  final VoidCallback? onLogoTap;

  const AppSearchBar({
    super.key,
    this.controller,
    this.onSearch,
    this.onLogoTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // N-mirror Brand Logo
          _buildBrandLogo(),
          const SizedBox(width: 10),

          // Search Field Pill
          Expanded(
            child: _buildSearchPill(context),
          ),
          const SizedBox(width: 10),

          // Gift Chest Reward Icon with Notification Badge
          //_buildRewardButton(),
        ],
      ),
    );
  }

  Widget _buildBrandLogo() {
    return GestureDetector(
      onTap: onLogoTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFF3B30), Color(0xFF8B0000)],
              ),
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: Colors.red.withOpacity(0.4),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Center(
              child: Icon(
                Icons.play_arrow_sharp,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'N-mirror',
            style: TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildSearchPill(BuildContext context) {
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: const Color(0xFF2B2A2E),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white.withOpacity(0.08),
          width: 0.8,
        ),
      ),
      padding: const EdgeInsets.only(left: 12, right: 6),
      child: Row(
        children: [
          const Icon(
            Icons.search_rounded,
            color: Color(0xFFB0B0B5),
            size: 20,
          ),

          const SizedBox(width: 8),

          Expanded(
            child: TextField(
              controller: controller,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13.5,
                fontWeight: FontWeight.w400,
              ),
              cursorColor: const Color(0xFF00D26A),
              textInputAction: TextInputAction.search,
              maxLines: 1,

              decoration: const InputDecoration(
                hintText: 'Enna Vilai',
                hintStyle: TextStyle(
                  color: Color(0xFFB0B0B5),
                  fontSize: 13.5,
                  fontWeight: FontWeight.w400,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),

              onSubmitted: (value) {
                onSearch?.call(value.trim());
              },
            ),
          ),

          GestureDetector(
            onTap: () {
              onSearch?.call(controller?.text.trim() ?? '');
            },
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 6,
              ),
              child: const Text(
                'Search',
                style: TextStyle(
                  color: Color(0xFF00D26A),
                  fontWeight: FontWeight.bold,
                  fontSize: 13.5,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }


}
