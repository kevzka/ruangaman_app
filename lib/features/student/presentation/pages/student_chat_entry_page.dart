import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/report_scope.dart';
import '../../../../app/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../features/reports/domain/entities/report.dart';
import '../../../../features/reports/domain/repositories/report_repository.dart';
import '../../../../shared/widgets/bottom_nav.dart';
import '../widgets/chat_option_card.dart';

/// Halaman "Masuk Chat" (S5).
/// Sumber desain: Figma `13 Prototype Student App` -> `S5 - Masuk Chat` (360 x 800).
///
/// Alur yang sudah tersambung ke database:
/// - "Mulai Chat Baru" -> langsung membuka ruang chat S6 dalam mode chat baru.
///   Tidak ada formulir/bottom sheet. Laporan dibuat di server saat siswa
///   mengirim pesan pertama, memakai topik, kategori, dan penanda anonim yang
///   dipilih di panel inline ruang chat.
/// - "Lanjut" -> memvalidasi kode tiket lewat RPC
///   `my_report_by_ticket_code`, lalu membuka ruang chat S6.
class StudentChatEntryPage extends StatefulWidget {
  const StudentChatEntryPage({super.key});

  @override
  State<StudentChatEntryPage> createState() => _StudentChatEntryPageState();
}

class _StudentChatEntryPageState extends State<StudentChatEntryPage> {
  final TextEditingController _ticketController = TextEditingController();

  bool _isBusy = false;

  @override
  void dispose() {
    _ticketController.dispose();
    super.dispose();
  }

  void _showPlaceholder(String title, String message) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.card),
        ),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: AppTextStyles.h2),
                const SizedBox(height: AppSpacing.s8),
                Text(
                  message,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.s24),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      minimumSize: const Size.fromHeight(44),
                    ),
                    child: const Text('Tutup'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openChatRoom(String ticketCode) {
    context.push(
      '${AppRoutes.studentChatRoom}?kode=${Uri.encodeComponent(ticketCode)}',
    );
  }

  /// Membuka ruang chat baru secara langsung (tanpa bottom sheet).
  ///
  /// Laporan belum dibuat di server pada tahap ini; laporan dibuat otomatis
  /// oleh [ChatRoomController] saat siswa mengirim pesan pertama.
  void _startNewChat() {
    if (_isBusy) return;
    context.push('${AppRoutes.studentChatRoom}?baru=1');
  }

  /// Validasi kode tiket ke server sebelum membuka ruang chat.
  Future<void> _continueWithTicket() async {
    if (_isBusy) return;
    final String code = _ticketController.text.trim();
    if (code.isEmpty) {
      _showPlaceholder(
        'Kode tiket belum diisi',
        'Masukkan kode tiket yang kamu terima, lalu tekan Lanjut.',
      );
      return;
    }

    setState(() => _isBusy = true);
    final ReportRepository repository = ReportScope.read(context).repository;
    final ReportResult<Report> result = await repository.findByTicketCode(code);
    if (!mounted) return;
    setState(() => _isBusy = false);

    if (!result.isSuccess || result.data == null) {
      final bool notFound = result.errorCode == ReportErrorCode.notFound;
      _showPlaceholder(
        notFound ? 'Kode tiket tidak ditemukan' : 'Gagal memeriksa kode tiket',
        result.errorMessage ??
            (notFound
                ? 'Pastikan kode tiket yang kamu masukkan benar dan dibuat '
                      'dari akun ini.'
                : 'Periksa koneksi internetmu lalu coba lagi.'),
      );
      return;
    }

    _openChatRoom(result.data!.ticketCode);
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
            AppSpacing.s16,
            AppSpacing.side,
            AppSpacing.s24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _buildHeader(context),
              const SizedBox(height: AppSpacing.s24),
              ChatOptionCard(
                title: 'Pakai kode tiket yang sudah ada',
                description:
                    'Masukkan kode yang kamu terima saat membuat laporan.',
                ticketController: _ticketController,
                isBusy: _isBusy,
                onContinue: _continueWithTicket,
              ),
              const SizedBox(height: AppSpacing.s16),
              ChatOptionCard(
                title: 'Mulai chat baru secara anonim',
                description:
                    'Langsung masuk ke ruang chat. Laporan kamu dibuat '
                    'otomatis saat mengirim pesan pertama.',
                isSecondary: true,
                isBusy: _isBusy,
                onStartNew: _startNewChat,
              ),
              const SizedBox(height: AppSpacing.s16),
              _buildNotice(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const AppBottomNav(
        currentIndex: null, // Tidak ada item yang dipilih di halaman ini
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: <Widget>[
        InkWell(
          onTap: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.push(AppRoutes.student);
            }
          },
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
        Text('Masuk Chat', style: AppTextStyles.h2),
      ],
    );
  }

  Widget _buildNotice() {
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
          Text(
            'Lupa kode tiket?',
            style: AppTextStyles.h3.copyWith(color: AppColors.text),
          ),
          const SizedBox(height: AppSpacing.s4),
          Text(
            'Kode lama tidak bisa ditemukan lagi. Memulai chat baru aman dan '
            'tetap anonim.',
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
