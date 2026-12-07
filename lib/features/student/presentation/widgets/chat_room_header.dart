import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';

/// Status tiket pada ruang chat siswa.
enum ChatTicketStatus {
  baru,
  diproses,
  selesai;

  String get label {
    switch (this) {
      case ChatTicketStatus.baru:
        return 'Baru';
      case ChatTicketStatus.diproses:
        return 'Diproses';
      case ChatTicketStatus.selesai:
        return 'Selesai';
    }
  }

  Color get badgeColor {
    switch (this) {
      case ChatTicketStatus.baru:
        return AppColors.primary;
      case ChatTicketStatus.diproses:
        return AppColors.warning;
      case ChatTicketStatus.selesai:
        return AppColors.secondary;
    }
  }
}

/// Header ruang chat: tombol kembali, nama "Guru BK", kode tiket, badge status.
class ChatRoomHeader extends StatelessWidget {
  const ChatRoomHeader({
    super.key,
    required this.ticketCode,
    required this.status,
    required this.onBack,
  });

  final String ticketCode;
  final ChatTicketStatus status;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.side,
        AppSpacing.s16,
        AppSpacing.side,
        AppSpacing.s12,
      ),
      child: Row(
        children: <Widget>[
          InkWell(
            onTap: onBack,
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F3F6),
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: const Icon(
                Icons.chevron_left_rounded,
                color: AppColors.text,
                size: 26,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text('Guru BK', style: AppTextStyles.h3),
                const SizedBox(height: 2),
                Text(
                  ticketCode,
                  style: AppTextStyles.small.copyWith(
                    color: AppColors.textSecondary,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s16,
              vertical: AppSpacing.s8,
            ),
            decoration: BoxDecoration(
              color: status.badgeColor,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Text(
              status.label,
              style: AppTextStyles.small.copyWith(
                color: AppColors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
