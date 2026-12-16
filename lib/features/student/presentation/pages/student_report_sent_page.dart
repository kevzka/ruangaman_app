import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';

/// Halaman "Laporan Terkirim" siswa (S3).
/// Sumber desain: Figma `13 Prototype Student App` -> `S3 - Laporan Terkirim`
/// (360 x 800).
///
/// Menampilkan kode tiket yang dibuat server (RPC `create_report`) dan
/// memberi pintasan ke ruang chat serta kembali ke Beranda.
///
/// Catatan terminologi: istilah peran di UI ini memakai "guru" (bukan
/// "Guru BK") sesuai keputusan produk.
class StudentReportSentPage extends StatefulWidget {
  const StudentReportSentPage({super.key, required this.ticketCode});

  /// Kode tiket laporan yang baru dibuat, mis. `RA-7K4Q-92XM`.
  final String ticketCode;

  @override
  State<StudentReportSentPage> createState() => _StudentReportSentPageState();
}

class _StudentReportSentPageState extends State<StudentReportSentPage> {
  bool _copied = false;

  Future<void> _copyCode() async {
    await Clipboard.setData(ClipboardData(text: widget.ticketCode));
    if (!mounted) return;
    setState(() => _copied = true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.side,
            AppSpacing.s32,
            AppSpacing.side,
            AppSpacing.s24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Center(child: _SuccessCircle()),
              const SizedBox(height: AppSpacing.s24),
              Text(
                'Laporanmu sudah kami terima',
                textAlign: TextAlign.center,
                style: AppTextStyles.h1,
              ),
              const SizedBox(height: AppSpacing.s12),
              Text(
                'Guru akan meninjau laporan ini. Kamu bisa memantau '
                'perkembangannya lewat kode tiket.',
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.s24),
              _buildTicketCard(),
              const SizedBox(height: AppSpacing.s16),
              const _TicketNotice(),
              const SizedBox(height: AppSpacing.s24),
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: () => context.push(
                    '${AppRoutes.studentChatRoom}'
                    '?kode=${Uri.encodeComponent(widget.ticketCode)}',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    minimumSize: const Size.fromHeight(48),
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('Chat dengan Guru'),
                ),
              ),
              const SizedBox(height: AppSpacing.s16),
              SizedBox(
                height: 44,
                child: TextButton(
                  onPressed: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.push(AppRoutes.student);
                    }
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    minimumSize: const Size.fromHeight(44),
                  ),
                  child: const Text('Kembali ke Beranda'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTicketCard() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s24),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: <Widget>[
          Text(
            'Kode tiket kamu',
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.s8),
          Text(
            widget.ticketCode,
            textAlign: TextAlign.center,
            style: AppTextStyles.h1.copyWith(fontSize: 28, letterSpacing: 1),
          ),
          const SizedBox(height: AppSpacing.s16),
          SizedBox(
            height: 48,
            width: 160,
            child: OutlinedButton(
              onPressed: _copyCode,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
                shape: const StadiumBorder(),
              ),
              child: Text(_copied ? 'Tersalin' : 'Salin'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Lingkaran centang hijau di bagian atas halaman S3.
class _SuccessCircle extends StatelessWidget {
  const _SuccessCircle();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 88,
      height: 88,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: Color(0xFFE3F5EA),
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.check_rounded,
        color: Color(0xFF3FA46A),
        size: 44,
      ),
    );
  }
}

/// Kotak peringatan "Simpan kode ini".
class _TicketNotice extends StatelessWidget {
  const _TicketNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: const Color(0xFFFDF3E3),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: const Border(
          left: BorderSide(color: AppColors.warning, width: 4),
        ),
      ),
      child: Text(
        'Simpan kode ini. Kode ini satu-satunya cara untuk melihat status '
        'dan melanjutkan chat.',
        style: AppTextStyles.body.copyWith(color: AppColors.text),
      ),
    );
  }
}
