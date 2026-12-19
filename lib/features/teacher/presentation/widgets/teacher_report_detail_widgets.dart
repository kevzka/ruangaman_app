import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';

/// Kartu putih standar untuk blok pada halaman Detail Laporan Guru (G4).
class ReportDetailCard extends StatelessWidget {
  const ReportDetailCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding:
          padding ??
          const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: const Color(0xFFE6EAF0)),
      ),
      child: child,
    );
  }
}

/// Baris label-value pada kartu "Detail laporan".
class ReportDetailRow extends StatelessWidget {
  const ReportDetailRow({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppTextStyles.label.copyWith(
                fontSize: 15,
                color: valueColor ?? AppColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Badge status laporan (Baru / Diproses / Selesai).
class ReportStatusBadge extends StatelessWidget {
  const ReportStatusBadge({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s16,
        vertical: AppSpacing.s8,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: AppTextStyles.label.copyWith(
          color: foregroundColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Baris berkas bukti (ikon dokumen + nama berkas), dapat diketuk untuk
/// mengunduh lewat signed URL.
class EvidenceFileTile extends StatelessWidget {
  const EvidenceFileTile({
    super.key,
    required this.fileName,
    this.subtitle,
    this.onTap,
  });

  final String fileName;

  /// Keterangan tambahan, mis. ukuran berkas.
  final String? subtitle;

  /// Bila disediakan, tile dapat diketuk (unduh bukti).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Widget content = Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s12,
        vertical: AppSpacing.s8,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F3F6),
        borderRadius: BorderRadius.circular(AppRadius.input),
      ),
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.insert_drive_file_outlined,
            size: 18,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  fileName,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body.copyWith(color: AppColors.text),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: AppTextStyles.small.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          if (onTap != null) ...<Widget>[
            const SizedBox(width: AppSpacing.s8),
            const Icon(
              Icons.download_rounded,
              size: 18,
              color: AppColors.primary,
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.input),
        child: content,
      ),
    );
  }
}

/// Banner informasi (mis. "Status laporan diubah menjadi Diproses.").
class ReportNoticeBanner extends StatelessWidget {
  const ReportNoticeBanner({
    super.key,
    required this.message,
    this.backgroundColor = const Color(0xFFE8F4EE),
  });

  final String message;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppRadius.input),
      ),
      child: Text(
        message,
        style: AppTextStyles.body.copyWith(color: AppColors.text),
      ),
    );
  }
}

/// Opsi status pada bottom sheet "Ubah status laporan".
class ReportStatusOption extends StatelessWidget {
  const ReportStatusOption({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primaryLight : const Color(0xFFF1F3F6),
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Container(
          // Target sentuh >= 44 tinggi.
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
          alignment: Alignment.centerLeft,
          child: Row(
            children: <Widget>[
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 22,
                color: selected ? const Color(0xFF2E6B58) : AppColors.secondary,
              ),
              const SizedBox(width: AppSpacing.s12),
              Text(
                label,
                style: AppTextStyles.h3.copyWith(
                  fontSize: 16,
                  color: AppColors.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
