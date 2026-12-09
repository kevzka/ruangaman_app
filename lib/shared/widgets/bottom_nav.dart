import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';

/// Bottom navigation generik yang dipakai bersama oleh Student dan Guru.
///
/// Sumber desain: Figma `antiBully` -> component set `Bottom Nav/Student`
/// (Beranda, Laporan, Chat, Profil) dan `Bottom Nav/Guru`
/// (Beranda, Laporan, Pesan, Profil).
///
/// Navigasi ditangani di dalam widget ini, bukan lewat callback dari luar.
/// Item dikonfigurasi lewat [items] agar file ini tidak terikat pada satu
/// peran dan dapat dipakai oleh fitur apa pun.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.currentIndex,
    this.items = AppBottomNav.studentItems,
  });

  /// Index tab yang sedang aktif. `null` berarti tidak ada tab aktif
  /// (halaman yang berada di luar keempat tab, misalnya "Masuk Chat").
  final int? currentIndex;

  /// Daftar item yang ditampilkan. Default adalah preset Student.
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

  /// Menentukan apakah preset Guru yang aktif.
  ///
  /// Preset Student dan Guru sama-sama punya 4 item dan hanya berbeda pada
  /// label item ke-3, jadi perbandingan dilakukan pada label itu. Ini aman
  /// untuk preset yang disalin, bukan hanya instance const yang sama.
  bool get _isTeacher {
    if (identical(items, teacherItems)) return true;
    if (identical(items, studentItems)) return false;
    return items.length > 2 && items[2].label == 'Pesan';
  }

  /// Menangani perpindahan tab ketika item ditekan.
  ///
  /// Tap pada tab yang sedang aktif diabaikan supaya tidak terjadi navigasi
  /// ulang yang tidak perlu.
  void _onItemTap(BuildContext context, int index) {
    if (index == currentIndex) return;

    if (_isTeacher) {
      switch (index) {
        case 0:
          context.go(AppRoutes.teacher);
        case 1:
          _showPlaceholder(context, 'Laporan', 'Halaman ini sedang dikerjakan.');
        case 2:
          context.go(AppRoutes.teacherMessages);
        default:
          _showPlaceholder(context, 'Profil', 'Halaman ini sedang dikerjakan.');
      }
      return;
    }

    switch (index) {
      case 0:
        context.go(AppRoutes.student);
      case 1:
        _showPlaceholder(context, 'Laporan Saya', 'Halaman ini sedang dikerjakan.');
      case 2:
        context.go(AppRoutes.studentChatList);
      default:
        _showPlaceholder(context, 'Profil Saya', 'Halaman ini sedang dikerjakan.');
    }
  }

  void _showPlaceholder(BuildContext context, String title, String message) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.card)),
      ),
      builder: (BuildContext sheetContext) {
        return Padding(
          padding: const EdgeInsets.all(AppSpacing.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: AppTextStyles.h2),
              const SizedBox(height: AppSpacing.s8),
              Text(
                message,
                style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        );
      },
    );
  }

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
                    onTap: () => _onItemTap(context, i),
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
