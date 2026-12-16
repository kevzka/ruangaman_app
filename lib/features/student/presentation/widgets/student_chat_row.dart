import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';

/// Kartu satu percakapan pada halaman "Chat Saya".
///
/// Sumber desain: Figma `13 Prototype Student App` -> `Chat Saya`
/// (frame `30:100`), kartu "Chat Row".
class StudentChatRow extends StatelessWidget {
  const StudentChatRow({
    super.key,
    required this.ticketCode,
    required this.lastMessage,
    required this.timeLabel,
    this.initials = '',
    this.hasUnread = false,
    this.onTap,
  });

  /// Kode tiket laporan yang menjadi percakapan.
  final String ticketCode;

  /// Cuplikan pesan terakhir.
  final String lastMessage;

  /// Label waktu relatif, misalnya "10:24" atau "Kemarin".
  final String timeLabel;

  /// Inisial untuk avatar.
  final String initials;

  /// True bila ada pesan baru yang belum dibaca.
  final bool hasUnread;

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
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s16,
            AppSpacing.s12,
            AppSpacing.s16,
            AppSpacing.s16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  _Avatar(initials: initials),
                  const SizedBox(width: AppSpacing.s12),
                  Expanded(
                    child: Text(
                      ticketCode,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.body.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                  if (hasUnread) ...<Widget>[
                    const SizedBox(width: AppSpacing.s8),
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.s12),
              Text(
                lastMessage,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.small.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.s4),
              Text(
                timeLabel,
                style: AppTextStyles.small.copyWith(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Avatar lingkaran dengan inisial.
class _Avatar extends StatelessWidget {
  const _Avatar({required this.initials});

  final String initials;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
      ),
      child: Text(
        initials,
        style: AppTextStyles.body.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppColors.white,
        ),
      ),
    );
  }
}
