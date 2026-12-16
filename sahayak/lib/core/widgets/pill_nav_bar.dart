import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';

import '../theme/app_colors.dart';

class NavItem {
  const NavItem(this.label, this.icon, this.activeIcon);
  final String label;
  final IconData icon;
  final IconData activeIcon;
}

/// Floating rounded bottom navigation shared by the guest, customer and
/// partner shells.
class PillNavBar extends StatelessWidget {
  const PillNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onTap,
  });
  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == index,
                    label: items[i].label,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(24),
                      onTap: () => onTap(i),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: items[i].label == 'Raju AI' ? 64 : 52,
                            height: items[i].label == 'Raju AI' ? 46 : 30,
                            decoration: BoxDecoration(
                              color: i == index
                                  ? const Color(0xFFD9E8CF)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(
                                items[i].label == 'Raju AI' ? 23 : 16,
                              ),
                            ),
                            child: items[i].label == 'Raju AI'
                                ? Container(
                                    margin: const EdgeInsets.all(3),
                                    decoration: const BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          AppColors.primary,
                                          Color(0xFF63B88A),
                                        ],
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.smart_toy_rounded,
                                      size: 25,
                                      color: Colors.white,
                                    ),
                                  )
                                : Icon(
                                    i == index
                                        ? items[i].activeIcon
                                        : items[i].icon,
                                    size: 20,
                                    color: i == index
                                        ? AppColors.primary
                                        : AppColors.text,
                                  ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            items[i].label,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: i == index
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: i == index
                                  ? AppColors.primary
                                  : AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
