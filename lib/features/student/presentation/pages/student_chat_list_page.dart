import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/report_scope.dart';
import '../../../../app/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../features/reports/domain/entities/report.dart';
import '../../../../shared/widgets/bottom_nav.dart';
import '../state/student_chat_list_controller.dart';
import '../widgets/student_chat_row.dart';

/// Halaman "Chat Saya" untuk akun siswa.
///
/// Sumber desain: Figma `13 Prototype Student App` -> `Chat Saya`
/// (360 x 800).
///
/// Isi halaman:
/// - Header "Chat" dengan jumlah percakapan.
/// - Daftar semua percakapan (satu laporan = satu percakapan dengan guru),
///   menampilkan kode tiket, cuplikan pesan terakhir, waktu, dan penanda
///   belum dibaca.
/// - CTA "Mulai Chat Baru" yang langsung membuka ruang chat baru (S6).
///
/// Data diambil dari view bermasking `reports_masked` dan diperbarui
/// realtime lewat Supabase.
class StudentChatListPage extends StatefulWidget {
  const StudentChatListPage({super.key});

  @override
  State<StudentChatListPage> createState() => _StudentChatListPageState();
}

class _StudentChatListPageState extends State<StudentChatListPage> {
  late final StudentChatListController _controller;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller = StudentChatListController(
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

  /// Membuka ruang chat untuk sebuah laporan.
  void _openConversation(Report report) {
    context.push(
      '${AppRoutes.studentChatRoom}'
      '?kode=${Uri.encodeComponent(report.ticketCode)}'
      '&id=${Uri.encodeComponent(report.id)}',
    );
  }

  /// CTA "Mulai Chat Baru": membuka ruang chat baru secara langsung.
  void _startNewChat() {
    context.push('${AppRoutes.studentChatRoom}?baru=1');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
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
        currentIndex: 2, // Chat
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
          Text('Chat', style: AppTextStyles.h3.copyWith(fontSize: 18)),
          const SizedBox(height: 2),
          Text(
            '${_controller.conversationCount} percakapan',
            style: AppTextStyles.small.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_controller.isLoading && _controller.allReports.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_controller.errorMessage != null && _controller.allReports.isEmpty) {
      return _buildErrorState();
    }

    final List<Report> reports = _controller.reports;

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
          const SizedBox(height: AppSpacing.s16),
          if (_controller.unreadErrorMessage != null) ...<Widget>[
            _buildUnreadErrorNotice(),
            const SizedBox(height: AppSpacing.s16),
          ],
          if (_controller.allReports.isEmpty)
            _buildEmptyState()
          else if (reports.isEmpty) ...<Widget>[
            _buildNoMatchingConversations(),
            const SizedBox(height: AppSpacing.s16),
            _buildCta(),
          ] else ...<Widget>[
            for (final Report report in reports) ...<Widget>[
              StudentChatRow(
                ticketCode: report.ticketCode,
                initials: _ticketCodeInitials(report.ticketCode),
                lastMessage: _lastMessage(report),
                timeLabel: _timeLabel(report.createdAt),
                hasUnread: _controller.isUnread(report),
                onTap: () => _openConversation(report),
              ),
              const SizedBox(height: AppSpacing.s12),
            ],
            const SizedBox(height: AppSpacing.s4),
            _buildCta(),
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
          for (final StudentChatFilter filter
              in StudentChatFilter.values) ...<Widget>[
            _ChatFilterChip(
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

  Widget _buildCta() {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: FilledButton(
        onPressed: _startNewChat,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
        ),
        child: const Text('Mulai Chat Baru', style: AppTextStyles.button),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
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
            'Mulai chat baru dan ceritakan kejadianmu. Percakapanmu '
            'selalu rahasia dan nama kamu tidak akan terlihat oleh guru.',
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.s24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: _startNewChat,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.card),
                ),
              ),
              child: const Text('Mulai Chat Baru', style: AppTextStyles.button),
            ),
          ),
        ],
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

  Widget _buildUnreadErrorNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: const Color(0xFFFDF3E3),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Text(
        'Status pesan belum dibaca belum dapat diperbarui. Tarik layar ke '
        'bawah untuk mencoba lagi.',
        style: AppTextStyles.small.copyWith(color: AppColors.text),
      ),
    );
  }

  Widget _buildErrorState() {
    return SingleChildScrollView(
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
              onPressed: () => _controller.refresh(),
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
    );
  }

  String _ticketCodeInitials(String ticketCode) {
    final int end = ticketCode.length < 2 ? ticketCode.length : 2;
    return ticketCode.substring(0, end).toUpperCase();
  }

  /// Cuplikan pesan terakhir pada baris percakapan.
  String _lastMessage(Report report) {
    final String preview = (report.lastMessagePreview ?? '').trim();
    if (preview.isNotEmpty) return preview;
    final String description = report.description.trim();
    if (description.isNotEmpty) return description;
    return report.title;
  }

  /// Label waktu: "HH:MM" untuk hari ini, "Kemarin" untuk kemarin.
  String _timeLabel(DateTime createdAt) {
    final DateTime now = DateTime.now();
    final DateTime date = createdAt.toLocal();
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

class _ChatFilterChip extends StatelessWidget {
  const _ChatFilterChip({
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
