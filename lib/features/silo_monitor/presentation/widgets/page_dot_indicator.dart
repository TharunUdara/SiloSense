import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

/// Smooth animated horizontal PageView dot indicator placed beneath the header.
class PageDotIndicator extends StatelessWidget {
  const PageDotIndicator({
    super.key,
    required this.currentPageIndex,
    required this.onPageSelected,
  });

  final int currentPageIndex;
  final ValueChanged<int> onPageSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(2, (index) {
          final isActive = index == currentPageIndex;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onPageSelected(index),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                width: isActive ? 26 : 7,
                height: 7,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: isActive
                      ? AppColors.grainAmber
                      : Colors.white.withValues(alpha: 0.25),
                  boxShadow: isActive
                      ? [
                          BoxShadow(
                            color: AppColors.grainAmber.withValues(alpha: 0.65),
                            blurRadius: 10,
                            spreadRadius: 0.5,
                          ),
                        ]
                      : null,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
