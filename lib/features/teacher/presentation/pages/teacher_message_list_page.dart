import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/report_scope.dart';
import '../../../../app/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../features/reports/domain/entities/report.dart';
import '../../../../shared/widgets/bottom_nav.dart';
import '../../../../shared/widgets/conversation_row.dart';
import '../state/teacher_message_list_controller.dart';

/// Halaman "Pesan" untuk akun guru.
///
/// Sumber desain: Figma `antiBully` -> page `14 Prototype Guru BK` ->
/// frame `G5` (daftar percakapan dengan penanda belum dibaca) dan `G5READ`
/// (semua pesan sudah dibaca) — 360 x 800.
///
/// Isi halaman:
/// - Header ringkas, pencarian kode tiket, dan filter status percakapan.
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
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller = TeacherMessageListController(
      ReportScope.read(context).repository,
    );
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
    _searchController.dispose();
    super.dispose();
  }

  /// Membuka ruang chat guru (G6) untuk sebuah percakapan.
  void _openConversation(TeacherThreadSummary thread) {
    context.push(
      '${AppRoutes.teacherChatRoom}'
      '?kode=${Uri.encodeComponent(thread.ticketCode)}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final String? error = _controller.errorMessage;
    return Scaffold(
      backgroundColor: AppColors.backgroundMint,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            _buildHeader(),
            if (error != null)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.side,
                  vertical: AppSpacing.s8,
                ),
                child: Text(
                  error,
                  style: AppTextStyles.small.copyWith(color: AppColors.danger),
                ),
              ),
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
    return Container(
      width: double.infinity,
      color: AppColors.white,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.side,
        AppSpacing.s12,
        AppSpacing.side,
        AppSpacing.s12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Pesan', style: AppTextStyles.h3.copyWith(fontSize: 18)),
          const SizedBox(height: 2),
          Text(
            _controller.hasUnread
                ? '${_controller.threads.length} percakapan · '
                      '${_controller.unreadConversationCount} belum dibaca'
                : '${_controller.threads.length} percakapan',
            style: AppTextStyles.small.copyWith(color: AppColors.textSecondary),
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

    final List<TeacherThreadSummary> threads = _controller.visibleThreads;

    return RefreshIndicator(
      onRefresh: _controller.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.side,
          AppSpacing.s16,
          AppSpacing.side,
          AppSpacing.s24,
        ),
        children: <Widget>[
          Text('Cari kode tiket', style: AppTextStyles.h3),
          const SizedBox(height: AppSpacing.s8),
          TextField(
            controller: _searchController,
            onChanged: _controller.setQuery,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(hintText: 'RA-XXXX-XXXX'),
          ),
          const SizedBox(height: AppSpacing.s16),
          _buildFilterRow(),
          if (_controller.hasUnread) ...<Widget>[
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _controller.markAllAsRead,
                icon: const Icon(Icons.done_all_rounded, size: 18),
                label: const Text('Tandai semua dibaca'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s8,
                  ),
                ),
              ),
            ),
          ] else
            const SizedBox(height: AppSpacing.s16),
          if (_controller.threads.isEmpty)
            _buildEmptyState()
          else if (threads.isEmpty)
            _buildNoMatchingConversations()
          else
            for (final TeacherThreadSummary thread in threads) ...<Widget>[
              ConversationRow(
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
      ),
    );
  }

  Widget _buildFilterRow() {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: <Widget>[
          for (final TeacherMessageFilter filter
              in TeacherMessageFilter.values) ...<Widget>[
            _MessageFilterChip(
              label: filter.label,
              selected: _controller.filter == filter,
              onTap: () => _controller.setFilter(filter),
            ),
            const SizedBox(width: AppSpacing.s8),
          ],
        ],
      ),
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
              'Percakapan yang memiliki pesan akan muncul di sini. '
              'Percakapan siswa selalu dirahasiakan.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondary,
              ),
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
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondary,
              ),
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

  Widget _buildNoMatchingConversations() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s32),
      child: Text(
        'Tidak ada percakapan yang cocok dengan pencarian atau filter.',
        textAlign: TextAlign.center,
        style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
      ),
    );
  }

  /// Label waktu: "HH:MM" untuk hari ini, "Kemarin" untuk kemarin, "DD/MM"
  /// untuk tanggal yang lebih lama.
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
    final bool isYesterday =
        date.year == yesterday.year &&
        date.month == yesterday.month &&
        date.day == yesterday.day;
    if (isYesterday) return 'Kemarin';
    final String dd = date.day.toString().padLeft(2, '0');
    final String month = date.month.toString().padLeft(2, '0');
    return '$dd/$month';
  }
}

class _MessageFilterChip extends StatelessWidget {
  const _MessageFilterChip({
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
      color: selected ? AppColors.primary : AppColors.white,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? AppColors.primary : const Color(0xFFD5DCE4),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Container(
          height: 44,
          constraints: const BoxConstraints(minWidth: 64),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
          alignment: Alignment.center,
          child: Text(
            label,
            style: AppTextStyles.body.copyWith(
              color: selected ? AppColors.white : AppColors.text,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
