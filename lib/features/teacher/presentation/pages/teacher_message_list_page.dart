import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/report_scope.dart';
import '../../../../app/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../features/reports/domain/entities/report.dart';
import '../../../../shared/widgets/bottom_nav.dart';
import '../state/teacher_message_list_controller.dart';
import '../widgets/teacher_conversation_row.dart';

/// Halaman "Pesan" untuk akun guru.
///
/// Sumber desain: Figma `antiBully` -> page `14 Prototype Guru BK` ->
/// frame `G5` (daftar percakapan dengan penanda belum dibaca) dan `G5READ`
/// (semua pesan sudah dibaca) — 360 x 800.
///
/// Isi halaman:
/// - Header "Pesan" dengan ringkasan jumlah percakapan belum dibaca.
/// - Aksi "Tandai semua dibaca" pada header.
/// - Daftar percakapan: kode tiket, cuplikan pesan terakhir, waktu, dan
///   lencana jumlah pesan belum dibaca.
///
/// Data diambil dari Supabase lewat view bermasking dan diperbarui realtime.
class TeacherMessageListPage extends StatefulWidget {
  const TeacherMessageListPage({super.key});

  @override
  State<TeacherMessageListPage> createState() => _TeacherMessageListPageState();
}

class _TeacherMessageListPageState extends State<TeacherMessageListPage> {
  late final TeacherMessageListController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TeacherMessageListController(ReportScope.read(context).repository);
    _controller.addListener(_onChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _controller.start());
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    _controller.dispose();
    super.dispose();
  }

  /// Membuka ruang chat guru (G6) untuk sebuah percakapan.
  void _openConversation(TeacherThreadSummary thread) {
    _controller.markAsRead(thread.report.id);
    context.push(
      '${AppRoutes.teacherChatRoom}'
      '?kode=${Uri.encodeComponent(thread.ticketCode)}',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundMint,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            _buildHeader(),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
      bottomNavigationBar: const AppBottomNav(
        currentIndex: 2, // Pesan
        items: AppBottomNav.teacherItems,
      ),
    );
  }

  Widget _buildHeader() {
    final int unread = _controller.unreadConversationCount;
    final bool allRead = !_controller.hasUnread;

    return Container(
      width: double.infinity,
      color: AppColors.white,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.side,
        AppSpacing.s12,
        AppSpacing.side,
        AppSpacing.s12,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (allRead)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.s8),
              child: IconButton(
                onPressed: () => context.go(AppRoutes.teacher),
                icon: const Icon(Icons.arrow_back_rounded),
                color: AppColors.text,
                tooltip: 'Kembali ke Beranda',
                constraints: const BoxConstraints(
                  minWidth: 44,
                  minHeight: 44,
                ),
              ),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Pesan',
                  style: AppTextStyles.h3.copyWith(fontSize: 18),
                ),
                const SizedBox(height: 2),
                Text(
                  allRead
                      ? 'Semua pesan sudah dibaca'
                      : '$unread percakapan belum dibaca',
                  style: AppTextStyles.small.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (!allRead)
            TextButton(
              onPressed: _controller.markAllAsRead,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                minimumSize: const Size(44, 44),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8),
              ),
              child: Text(
                'Tandai semua\ndibaca',
                textAlign: TextAlign.right,
                style: AppTextStyles.small.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_controller.isLoading && _controller.threads.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_controller.errorMessage != null && _controller.threads.isEmpty) {
      return _buildErrorState();
    }

    if (_controller.threads.isEmpty) {
      return _buildEmptyState();
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.side,
        AppSpacing.s16,
        AppSpacing.side,
        AppSpacing.s24,
      ),
      children: <Widget>[
        for (final TeacherThreadSummary thread in _controller.threads) ...<Widget>[
          TeacherConversationRow(
            ticketCode: thread.ticketCode,
            preview: thread.lastMessagePreview ?? thread.report.title,
            timeLabel: _timeLabel(
              thread.lastMessageAt ?? thread.report.createdAt,
            ),
            unreadCount: _controller.unreadOf(thread),
            onTap: () => _openConversation(thread),
          ),
          const SizedBox(height: AppSpacing.s12),
        ],
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 96,
              height: 96,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: Color(0xFFEAF1F9),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.chat_bubble_rounded,
                color: Color(0xFF3E6A99),
                size: 40,
              ),
            ),
            const SizedBox(height: AppSpacing.s24),
            Text('Belum ada percakapan', style: AppTextStyles.h2),
            const SizedBox(height: AppSpacing.s8),
            Text(
              'Laporan yang kamu tangani akan muncul di sini. '
              'Percakapan siswa selalu dirahasiakan.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.cloud_off_rounded,
              color: AppColors.textSecondary,
              size: 40,
            ),
            const SizedBox(height: AppSpacing.s16),
            Text('Gagal memuat percakapan', style: AppTextStyles.h2),
            const SizedBox(height: AppSpacing.s8),
            Text(
              _controller.errorMessage ??
                  'Periksa koneksi internetmu lalu coba lagi.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.s24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                onPressed: _controller.refresh,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.card),
                  ),
                ),
                child: const Text('Coba lagi'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Label waktu: "HH:MM" untuk hari ini, "Kemarin" untuk kemarin.
  String _timeLabel(DateTime value) {
    final DateTime now = DateTime.now();
    final DateTime date = value.toLocal();
    final bool isToday =
        date.year == now.year && date.month == now.month && date.day == now.day;
    if (isToday) {
      final String hh = date.hour.toString().padLeft(2, '0');
      final String mm = date.minute.toString().padLeft(2, '0');
      return '$hh:$mm';
    }
    final DateTime yesterday = now.subtract(const Duration(days: 1));
    final bool isYesterday = date.year == yesterday.year &&
        date.month == yesterday.month &&
        date.day == yesterday.day;
    if (isYesterday) return 'Kemarin';
    final String dd = date.day.toString().padLeft(2, '0');
    final String mm = date.minute.toString().padLeft(2, '0');
    return '$dd/$date.month $mm';
  }
}
