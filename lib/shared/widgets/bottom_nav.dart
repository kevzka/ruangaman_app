import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';

/// Bottom navigation generik yang dipakai bersama oleh Student dan Guru.
///
/// Sumber desain: Figma `antiBully` → component set `Bottom Nav/Student`
/// (Beranda, Laporan, Chat, Profil) dan `Bottom Nav/Guru`
/// (Beranda, Laporan, Pesan, Profil).
///
/// Item dikonfigurasi lewat [items] agar file ini tidak terikat pada satu
/// peran dan dapat dipakai oleh fitur apa pun.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onSelected,
    this.items = AppBottomNav.studentItems,
  });

  final int? currentIndex;
  final ValueChanged<int> onSelected;
  final List<BottomNavItem> items;

  /// Preset Student: Beranda, Laporan, Chat, Profil.
  static const List<BottomNavItem> studentItems = <BottomNavItem>[
    BottomNavItem(label: 'Beranda', icon: Icons.home_outlined),
    BottomNavItem(label: 'Laporan', icon: Icons.description_outlined),
    BottomNavItem(label: 'Chat', icon: Icons.chat_bubble_outline_rounded),
    BottomNavItem(label: 'Profil', icon: Icons.person_outline_rounded),
  ];

  /// Preset Guru: Beranda, Laporan, Pesan, Profil.
  static const List<BottomNavItem> teacherItems = <BottomNavItem>[
    BottomNavItem(label: 'Beranda', icon: Icons.home_outlined),
    BottomNavItem(label: 'Laporan', icon: Icons.description_outlined),
    BottomNavItem(label: 'Pesan', icon: Icons.chat_bubble_outline_rounded),
    BottomNavItem(label: 'Profil', icon: Icons.person_outline_rounded),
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
                  child: _BottomNavTile(
                    item: items[i],
                    selected: currentIndex != null && i == currentIndex,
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

class _BottomNavTile extends StatelessWidget {
  const _BottomNavTile({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final BottomNavItem item;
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

/// Satu item pada [AppBottomNav].
class BottomNavItem {
  const BottomNavItem({required this.label, required this.icon});

  final String label;
  final IconData icon;
}