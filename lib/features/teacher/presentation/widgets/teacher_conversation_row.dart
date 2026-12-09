import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';

/// Satu baris percakapan pada halaman "Pesan" untuk guru.
///
/// Sumber desain: Figma `antiBully` -> page `14 Prototype Guru BK` ->
/// frame `G5` / `G5READ`, kartu percakapan (hotspot
/// "Hotspot - Percakapan RA-XXXX-XXXX").
///
/// Isi baris:
/// - Kode tiket (biru, semibold) di kiri atas.
/// - Waktu (mis. "09:42" / "Kemarin") di kanan atas.
/// - Cuplikan pesan terakhir di kiri bawah.
class TeacherConversationRow extends StatelessWidget {
  const TeacherConversationRow({
    super.key,
    required this.ticketCode,
    required this.preview,
    required this.timeLabel,
    this.unreadCount = 0,
    this.onTap,
  });

  /// Kode tiket percakapan, misalnya "RA-7K4Q-92XM".
  final String ticketCode;

  /// Cuplikan pesan terakhir.
  final String preview;

  /// Label waktu relatif, misalnya "09:42" atau "Kemarin".
  final String timeLabel;

  /// Jumlah pesan yang belum dibaca guru.
  final int unreadCount;

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s16,
            vertical: AppSpacing.s12,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: const Color(0xFFE6EAF0)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      ticketCode,
                      style: AppTextStyles.label.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s4),
                    Text(
                      preview,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.small.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Text(
                    timeLabel,
                    style: AppTextStyles.small.copyWith(fontSize: 11),
                  ),
                  if (unreadCount > 0) ...<Widget>[
                    const SizedBox(height: AppSpacing.s8),
                    _UnreadBadge(count: unreadCount),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lencana jumlah pesan belum dibaca (lingkaran biru).
class _UnreadBadge extends StatelessWidget {
  const _UnreadBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
      ),
      child: Text(
        '$count',
        style: AppTextStyles.small.copyWith(
          fontSize: 11,
          color: AppColors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
