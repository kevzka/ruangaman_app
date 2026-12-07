import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';

/// Bottom navigation Student App.
/// Sumber desain: Figma `13 Prototype Student App` â†’ component set
/// `Bottom Nav/Student` (Beranda, Laporan, Chat, Profil).
class StudentBottomNav extends StatelessWidget {
  const StudentBottomNav({
    super.key,
    required this.currentIndex,
    required this.onSelected,
  });

  final int currentIndex;
  final ValueChanged<int> onSelected;

  static const List<StudentNavItem> items = <StudentNavItem>[
    StudentNavItem(label: 'Beranda', icon: Icons.home_outlined),
    StudentNavItem(label: 'Laporan', icon: Icons.description_outlined),
    StudentNavItem(label: 'Chat', icon: Icons.chat_bubble_outline_rounded),
    StudentNavItem(label: 'Profil', icon: Icons.person_outline_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: Color(0xFFE3E8EE))),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 72,
          child: Row(
            children: <Widget>[
              for (int i = 0; i < items.length; i++)
                Expanded(
                  child: _StudentNavTile(
                    item: items[i],
                    selected: i == currentIndex,
                    onTap: () => onSelected(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudentNavTile extends StatelessWidget {
  const _StudentNavTile({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final StudentNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color color = selected ? AppColors.primary : AppColors.textSecondary;
    return InkWell(
      onTap: onTap,
      child: Container(
        // Target sentuh >= 44 x 44 (tinggi item 56, lebar 1/4 layar).
        height: 56,
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(item.icon, size: 22, color: color),
            const SizedBox(height: AppSpacing.s4),
            Text(
              item.label,
              style: AppTextStyles.small.copyWith(
                color: color,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StudentNavItem {
  const StudentNavItem({required this.label, required this.icon});

  final String label;
  final IconData icon;
}
