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
/// - "Mulai Chat Baru" -> membuat laporan baru lewat RPC `create_report`,
///   lalu membuka ruang chat S6 dengan kode tiket yang dibuat server.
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
        );
      },
    );
  }

  void _openChatRoom(String ticketCode) {
    context.go(
      '${AppRoutes.studentChatRoom}?kode=${Uri.encodeComponent(ticketCode)}',
    );
  }

  /// Membuka formulir singkat: judul kejadian + pilihan anonim.
  Future<void> _startNewChat() async {
    if (_isBusy) return;
    final _NewChatRequest? request = await showModalBottomSheet<_NewChatRequest>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.card)),
      ),
      builder: (BuildContext sheetContext) => const _NewChatSheet(),
    );
    if (request == null || !mounted) return;

    setState(() => _isBusy = true);
    final ReportRepository repository = ReportScope.read(context).repository;
    final ReportResult<Report> result = await repository.createReport(
      title: request.title,
      description: request.description,
      category: request.category,
      isAnonymous: request.isAnonymous,
    );
    if (!mounted) return;
    setState(() => _isBusy = false);

    if (!result.isSuccess) {
      _showPlaceholder('Gagal membuat laporan', result.errorMessage ?? '');
      return;
    }

    _showTicketCreated(result.data!.ticketCode);
  }

  void _showTicketCreated(String ticketCode) {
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
              Text('Laporan berhasil dibuat', style: AppTextStyles.h2),
              const SizedBox(height: AppSpacing.s8),
              Text(
                'Simpan kode tiket ini. Kamu tetap anonim dan bisa kembali '
                'membuka percakapan kapan saja memakai kode tersebut.',
                style: AppTextStyles.body.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.s16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.s16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF1F9),
                  borderRadius: BorderRadius.circular(AppRadius.card),
                ),
                child: Text(
                  ticketCode,
                  style: AppTextStyles.h2.copyWith(color: AppColors.primary),
                ),
              ),
              const SizedBox(height: AppSpacing.s24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    _openChatRoom(ticketCode);
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: const Text('Masuk ke ruang chat'),
                ),
              ),
            ],
          ),
        );
      },
    );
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

    if (!result.isSuccess) {
      _showPlaceholder(
        'Kode tiket tidak ditemukan',
        result.errorMessage ??
            'Pastikan kode tiket yang kamu masukkan benar dan dibuat dari '
                'akun ini.',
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
                    'Sistem membuat kode baru untukmu. Kamu tetap anonim dan '
                    'tidak perlu mengisi data pribadi.',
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
      bottomNavigationBar: AppBottomNav(
        currentIndex: 2,
        onSelected: (int index) {
          if (index == 0) {
            context.go(AppRoutes.student);
          } else if (index == 1) {
            _showPlaceholder('Laporan Saya', 'Halaman ini sedang dikerjakan.');
          } else if (index == 3) {
            _showPlaceholder('Profil Saya', 'Halaman ini sedang dikerjakan.');
          }
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: <Widget>[
        InkWell(
          onTap: () => context.go(AppRoutes.student),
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

/// Data formulir "Mulai Chat Baru".
class _NewChatRequest {
  const _NewChatRequest({
    required this.title,
    required this.description,
    required this.category,
    required this.isAnonymous,
  });

  final String title;
  final String description;
  final ReportCategory category;
  final bool isAnonymous;
}

/// Formulir singkat untuk membuat laporan baru.
class _NewChatSheet extends StatefulWidget {
  const _NewChatSheet();

  @override
  State<_NewChatSheet> createState() => _NewChatSheetState();
}

class _NewChatSheetState extends State<_NewChatSheet> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  ReportCategory _category = ReportCategory.perundungan;
  bool _isAnonymous = true;
  String? _error;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _submit() {
    final String title = _titleController.text.trim();
    if (title.length < 3) {
      setState(() => _error = 'Tuliskan judul minimal 3 karakter.');
      return;
    }
    Navigator.of(context).pop(
      _NewChatRequest(
        title: title,
        description: _descriptionController.text.trim(),
        category: _category,
        isAnonymous: _isAnonymous,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.s24,
        right: AppSpacing.s24,
        top: AppSpacing.s24,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.s24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('Mulai laporan baru', style: AppTextStyles.h2),
            const SizedBox(height: AppSpacing.s8),
            Text(
              'Identitas kamu tetap aman. Pilih cara kamu ingin bercerita.',
              style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.s16),
            Text('Judul kejadian', style: AppTextStyles.label),
            const SizedBox(height: AppSpacing.s8),
            TextField(
              controller: _titleController,
              style: AppTextStyles.body,
              decoration: const InputDecoration(
                hintText: 'Contoh: Diganggu teman sekelas',
              ),
            ),
            const SizedBox(height: AppSpacing.s16),
            Text('Ceritakan lebih detail (opsional)', style: AppTextStyles.label),
            const SizedBox(height: AppSpacing.s8),
            TextField(
              controller: _descriptionController,
              minLines: 2,
              maxLines: 4,
              style: AppTextStyles.body,
              decoration: const InputDecoration(
                hintText: 'Apa yang terjadi? Kapan dan di mana?',
              ),
            ),
            const SizedBox(height: AppSpacing.s16),
            Text('Jenis kejadian', style: AppTextStyles.label),
            const SizedBox(height: AppSpacing.s8),
            Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: <Widget>[
                for (final ReportCategory category in ReportCategory.values)
                  ChoiceChip(
                    label: Text(category.label),
                    selected: _category == category,
                    onSelected: (_) => setState(() => _category = category),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.s16),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: _isAnonymous,
              onChanged: (bool value) => setState(() => _isAnonymous = value),
              title: Text('Kirim secara anonim', style: AppTextStyles.label),
              subtitle: Text(
                _isAnonymous
                    ? 'Nama kamu tidak akan terlihat oleh guru.'
                    : 'Nama kamu terlihat oleh guru yang menangani laporan.',
                style: AppTextStyles.small,
              ),
            ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: AppSpacing.s8),
              Text(
                _error!,
                style: AppTextStyles.small.copyWith(color: AppColors.danger),
              ),
            ],
            const SizedBox(height: AppSpacing.s16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  minimumSize: const Size.fromHeight(48),
                ),
                child: const Text('Buat laporan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
