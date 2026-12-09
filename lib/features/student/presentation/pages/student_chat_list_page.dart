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
/// - Daftar percakapan (satu laporan = satu percakapan dengan guru),
///   menampilkan nama guru, cuplikan pesan terakhir, waktu, dan penanda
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

  @override
  void initState() {
    super.initState();
    _controller = StudentChatListController(ReportScope.read(context).repository);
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

  /// Membuka ruang chat untuk sebuah laporan dan menandai sudah dibaca.
  void _openConversation(Report report) {
    _controller.markAsRead(report.id);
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
          Text(
            'Chat',
            style: AppTextStyles.h3.copyWith(fontSize: 18),
          ),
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
    if (_controller.isLoading && _controller.reports.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_controller.errorMessage != null && _controller.reports.isEmpty) {
      return _buildErrorState();
    }

    if (_controller.reports.isEmpty) {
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
        for (final Report report in _controller.reports) ...<Widget>[
          StudentChatRow(
            name: _displayName(report),
            initials: _initials(report),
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
    return SingleChildScrollView(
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

  /// Nama lawan bicara pada baris percakapan.
  ///
  /// Nama guru dimasking database; untuk laporan yang belum ada guru yang
  /// menanganinya ditampilkan sebagai "Counselling" sesuai prototype.
  String _displayName(Report report) {
    final String teacher = report.displayTeacherName.trim();
    if (teacher.isNotEmpty) return teacher;
    if (report.isHandled) return 'Guru Anonim';
    return 'Counselling';
  }

  String _initials(Report report) {
    final String name = _displayName(report);
    final List<String> parts = name
        .split(RegExp(r'\s+'))
        .where((String part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'C';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts.first.substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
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
    final bool isYesterday = date.year == yesterday.year &&
        date.month == yesterday.month &&
        date.day == yesterday.day;
    if (isYesterday) return 'Kemarin';
    final String dd = date.day.toString().padLeft(2, '0');
    final String mm = date.minute.toString().padLeft(2, '0');
    return '$dd/$date.month $mm';
  }
}