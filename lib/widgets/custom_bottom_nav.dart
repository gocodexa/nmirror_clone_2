import 'package:flutter/material.dart';

class CustomBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onIndexChanged;

  const CustomBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onIndexChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF14151B),
        border: Border(
          top: BorderSide(
            color: Colors.white.withOpacity(0.06),
            width: 0.8,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // 1. Home
              _buildNavItem(
                index: 0,
                icon: Icons.home_rounded,
                label: 'Home',
                isActive: currentIndex == 0,
                activeColor: const Color(0xFF00D26A),
              ),

              // 2. NovelHub with "HOT" Badge
              _buildNovelHubItem(
                isActive: currentIndex == 1,
              ),

              // 3. Center Elevated "Shorts" Button
              _buildShortsCenterButton(
                isActive: currentIndex == 2,
              ),

              // 4. Downloads
              // _buildNavItem(
              //   index: 3,
              //   icon: Icons.download_for_offline_outlined,
              //   label: 'Downloads',
              //   isActive: currentIndex == 3,
              // ),

              // 5. Me with Red Notification Dot
              _buildMeItem(
                isActive: currentIndex == 3,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required String label,
    required bool isActive,
    Color activeColor = Colors.white,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: () => onIndexChanged(index),
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 24,
              color: isActive ? activeColor : const Color(0xFF8E8E93),
            ),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: TextStyle(
                  color: isActive ? activeColor : const Color(0xFF8E8E93),
                  fontSize: 10.5,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                ),
                maxLines: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNovelHubItem({required bool isActive}) {
    return Expanded(
      child: GestureDetector(
        onTap: () => onIndexChanged(1),
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  Icons.menu_book_rounded,
                  size: 24,
                  color: isActive ? Colors.white : const Color(0xFF8E8E93),
                ),
                Positioned(
                  top: -5,
                  right: -14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFF3B30), Color(0xFFFF5252)],
                      ),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'HOT',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 7.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.2,
                        height: 1.0,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'NovelHub',
                style: TextStyle(
                  color: isActive ? Colors.white : const Color(0xFF8E8E93),
                  fontSize: 10.5,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                ),
                maxLines: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShortsCenterButton({required bool isActive}) {
    return Expanded(
      child: GestureDetector(
        onTap: () => onIndexChanged(2),
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Circular Avatar/Play Frame
            Stack(
              alignment: Alignment.center,
              children: [
                Icon(
                  Icons.face_retouching_natural_rounded,
                  color: isActive ? Color(0xFF00D26A) : Colors.white.withOpacity(0.35),
                  size: 28,
                ),
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.65),
                    shape: BoxShape.circle,
                  ),
                  child:  Center(
                    child: Icon(
                      Icons.play_arrow_rounded,
                      color: isActive? Color(0xFF00D26A) : Colors.white,
                      size: 15,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
             FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'Shorts',
                style: TextStyle(
                  color: isActive ? Color(0xFF00D26A) : Colors.white,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMeItem({required bool isActive}) {
    return Expanded(
      child: GestureDetector(
        onTap: () => onIndexChanged(3), // Me is now index 3
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  isActive
                      ? Icons.person_rounded
                      : Icons.person_outline_rounded,
                  size: 24,
                  color: isActive
                      ? const Color(0xFF00D26A)
                      : const Color(0xFF8E8E93),
                ),

                // Notification dot
                Positioned(
                  top: 0,
                  right: -2,
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFF3B30),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 3),

            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'Me',
                style: TextStyle(
                  color: isActive
                      ? const Color(0xFF00D26A)
                      : const Color(0xFF8E8E93),
                  fontSize: 10.5,
                  fontWeight: isActive
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
                maxLines: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
