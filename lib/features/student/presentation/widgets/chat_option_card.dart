import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';

/// Kartu opsi pada halaman "Masuk Chat".
/// Dua varian isi:
/// - [isSecondary] false -> judul "Pakai kode tiket yang sudah ada" + field
///   kode tiket + tombol utama "Lanjut".
/// - [isSecondary] true  -> judul "Mulai chat baru secara anonim" + tombol
///   sekunder "Mulai Chat Baru".
class ChatOptionCard extends StatelessWidget {
  const ChatOptionCard({
    super.key,
    required this.title,
    required this.description,
    this.isSecondary = false,
    this.ticketController,
    this.onContinue,
    this.onStartNew,
  });

  final String title;
  final String description;
  final bool isSecondary;
  final TextEditingController? ticketController;
  final VoidCallback? onContinue;
  final VoidCallback? onStartNew;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s24),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title, style: AppTextStyles.h2),
          const SizedBox(height: AppSpacing.s8),
          Text(
            description,
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.s16),
          if (isSecondary)
            _SecondaryAction(label: 'Mulai Chat Baru', onPressed: onStartNew)
          else ...<Widget>[
            Text('Kode tiket', style: AppTextStyles.label),
            const SizedBox(height: AppSpacing.s8),
            TextField(
              controller: ticketController,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => onContinue?.call(),
              style: AppTextStyles.body,
              decoration: const InputDecoration(
                hintText: 'RA-7K4Q-92XM',
                contentPadding: EdgeInsets.symmetric(
                  horizontal: AppSpacing.s16,
                  vertical: AppSpacing.s12,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s16),
            _PrimaryAction(label: 'Lanjut', onPressed: onContinue),
          ],
        ],
      ),
    );
  }
}

class _PrimaryAction extends StatelessWidget {
  const _PrimaryAction({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: Material(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(AppRadius.bigButton),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppRadius.bigButton),
          child: Center(
            child: Text(
              label,
              style: AppTextStyles.button.copyWith(color: AppColors.white),
            ),
          ),
        ),
      ),
    );
  }
}

class _SecondaryAction extends StatelessWidget {
  const _SecondaryAction({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 46,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.bigButton),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppRadius.bigButton),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.bigButton),
              border: Border.all(color: AppColors.primary, width: 1),
            ),
            child: Text(
              label,
              style: AppTextStyles.button.copyWith(color: AppColors.primary),
            ),
          ),
        ),
      ),
    );
  }
}
