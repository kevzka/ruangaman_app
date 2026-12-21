import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../state/student_report_form_controller.dart';

/// Header formulir laporan: tombol kembali + judul "Lapor Kejadian".
///
/// Sumber desain: Figma `13 Prototype Student App` -> `S2 L1 - Form Laporan
/// (Langkah 1)` (tombol `Back - Kembali`, 44 x 44).
class ReportFormHeader extends StatelessWidget {
  const ReportFormHeader({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Material(
          color: const Color(0xFFF1F3F6),
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: InkWell(
            onTap: onBack,
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: const SizedBox(
              width: 44,
              height: 44,
              child: Icon(
                Icons.chevron_left_rounded,
                color: AppColors.text,
                size: 26,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.s12),
        Text('Lapor Kejadian', style: AppTextStyles.h2),
      ],
    );
  }
}

/// Indikator progres 3 langkah.
///
/// Sumber desain: Figma `S2 L1/L2/L3` — bar "`Langkah N dari 3`" dan tiga
/// garis progres (aktif = biru primary, belum = abu-abu).
class ReportStepProgress extends StatelessWidget {
  const ReportStepProgress({super.key, required this.step});

  /// Langkah aktif (1..3).
  final int step;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Langkah $step dari 3',
          style: AppTextStyles.body.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.s8),
        Row(
          children: <Widget>[
            for (int i = 1; i <= 3; i++) ...<Widget>[
              Expanded(
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: i <= step
                        ? AppColors.primary
                        : const Color(0xFFDCE1E6),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
              if (i < 3) const SizedBox(width: AppSpacing.s12),
            ],
          ],
        ),
      ],
    );
  }
}

/// Chip pilihan (jenis kejadian).
class ReportChoiceChip extends StatelessWidget {
  const ReportChoiceChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.pill);

    return Material(
      color: AppColors.white,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s16,
            vertical: AppSpacing.s12,
          ),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.border,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Text(
            label,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.body.copyWith(
              color: AppColors.text,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}

/// Panel pesan validasi gagal (state `S2 ERR`).
class ReportValidationError extends StatelessWidget {
  const ReportValidationError({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s12),
      child: Text(
        message,
        style: AppTextStyles.body.copyWith(color: AppColors.danger),
      ),
    );
  }
}

/// Kotak unggah bukti.
///
/// Sumber desain: Figma `S2 L2` -> "`Bukti (opsional): foto atau tangkapan
/// layar`" dengan tombol "+ Unggah foto atau tangkapan layar".
class ReportEvidenceUploader extends StatelessWidget {
  const ReportEvidenceUploader({
    super.key,
    required this.hasEvidence,
    required this.onPick,
    required this.onRemove,
  });

  final bool hasEvidence;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: InkWell(
        onTap: onPick,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.s16),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.primary, width: 1.5),
                ),
                child: Icon(
                  hasEvidence ? Icons.check_rounded : Icons.add_rounded,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: AppSpacing.s16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      hasEvidence
                          ? 'Bukti terlampir'
                          : 'Unggah foto atau tangkapan layar',
                      style: AppTextStyles.h3,
                    ),
                    const SizedBox(height: AppSpacing.s4),
                    Text(
                      'PNG atau JPG, maksimal 5 MB',
                      style: AppTextStyles.small,
                    ),
                  ],
                ),
              ),
              if (hasEvidence)
                TextButton.icon(
                  onPressed: onRemove,
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: const Text('Batal'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s8,
                    ),
                    minimumSize: const Size(0, 40),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Panel informasi privasi (Langkah 2).
class ReportPrivacyNotice extends StatelessWidget {
  const ReportPrivacyNotice({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF1F9),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Kamu tetap bisa anonim', style: AppTextStyles.h3),
          const SizedBox(height: AppSpacing.s4),
          Text(
            'Pilih anonimitas sebelum mengirim. Bukti yang dilampirkan dapat '
            'dilihat guru yang menangani laporan.',
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// Kartu ringkasan laporan (Langkah 3).
class ReportSummaryCard extends StatelessWidget {
  const ReportSummaryCard({
    super.key,
    required this.rows,
    required this.anonymous,
    required this.onAnonymousChanged,
  });

  /// Baris ringkasan: label di kiri, nilai di kanan.
  final List<({String label, String value})> rows;

  final bool anonymous;
  final ValueChanged<bool> onAnonymousChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.all(AppSpacing.s16),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text('Kirim sebagai anonim', style: AppTextStyles.h3),
                    const SizedBox(height: AppSpacing.s4),
                    Text(
                      'Nama dan kelas kamu tidak akan terlihat oleh guru.',
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Switch(
                value: anonymous,
                onChanged: onAnonymousChanged,
                activeThumbColor: AppColors.white,
                activeTrackColor: AppColors.primary,
                inactiveThumbColor: AppColors.white,
                inactiveTrackColor: AppColors.border,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.s16),
        Container(
          padding: const EdgeInsets.all(AppSpacing.s16),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text('Ringkasan laporan', style: AppTextStyles.h3),
              const SizedBox(height: AppSpacing.s12),
              for (final ({String label, String value}) row in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.s8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        flex: 4,
                        child: Text(
                          row.label,
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 5,
                        child: Text(
                          row.value,
                          textAlign: TextAlign.right,
                          style: AppTextStyles.body.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Bottom sheet pilihan lokasi.
///
/// Sumber desain: Figma `13 Prototype Student App` -> `OV LOC - Bottom Sheet
/// Lokasi`.
class ReportLocationSheet extends StatelessWidget {
  const ReportLocationSheet({
    super.key,
    required this.options,
    required this.onSelected,
    this.selectedOption, // Tambahkan ini
  });

  final List<ReportLocation> options;
  final ValueChanged<ReportLocation> onSelected;
  final ReportLocation? selectedOption;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          0,
          AppSpacing.s12,
          0,
          AppSpacing.s24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Center(
              child: Container(
                width: 48,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s24),
              child: Text(
                'Pilih lokasi atau platform',
                style: AppTextStyles.h2,
              ),
            ),
            const SizedBox(height: AppSpacing.s12),
            Flexible(
              child: RadioGroup<ReportLocation>(
                groupValue: selectedOption,
                onChanged: (ReportLocation? value) {
                  if (value != null) {
                    onSelected(value);
                  }
                },
                child: ListView(
                  shrinkWrap: true,
                  children: <Widget>[
                    for (final ReportLocation option in options)
                      RadioListTile<ReportLocation>(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s24,
                        ),
                        value: option,
                        activeColor: AppColors.primary,
                        controlAffinity: ListTileControlAffinity.trailing,
                        title: Text(option.label, style: AppTextStyles.body),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  minimumSize: const Size.fromHeight(48),
                  shape: const StadiumBorder(),
                ),
                child: const Text('Batal'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
