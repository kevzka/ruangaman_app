import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/report_scope.dart';
import '../../../../app/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../features/reports/domain/entities/report.dart';
import '../../../../shared/widgets/bottom_nav.dart';
import '../state/teacher_home_controller.dart';
import '../widgets/teacher_message_row.dart';
import '../widgets/teacher_report_card.dart';
import '../widgets/teacher_stat_card.dart';

/// Beranda Guru.
/// Sumber desain: Figma `antiBully` -> prototype Guru (frame `G2`) -> `G2`
/// (360 x 917).
///
/// Seluruh isi halaman dibaca dari Supabase:
/// - Statistik = hitungan laporan berdasarkan status.
/// - "Perlu ditindaklanjuti" = laporan berstatus `open` dari Form Laporan.
/// - "Pesan belum dibaca" = thread yang sudah diklaim guru ini, dengan
///   jumlah pesan siswa yang belum dibuka sejak batas baca terakhir.
/// - "Chat perlu dibalas" = percakapan Chat Langsung yang belum diklaim.
class TeacherHomePage extends StatefulWidget {
  const TeacherHomePage({super.key, this.name, this.phone});

  final String? name;
  final String? phone;

  @override
  State<TeacherHomePage> createState() => _TeacherHomePageState();
}

class _TeacherHomePageState extends State<TeacherHomePage> {
  late final TeacherHomeController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TeacherHomeController(ReportScope.read(context).repository);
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

  /// Membuka halaman detail laporan guru (G4).
  void _openReportDetail(String ticketCode) {
    context.push(
      '${AppRoutes.teacherReportDetail}'
      '?kode=${Uri.encodeComponent(ticketCode)}',
    );
  }

  /// Membuka ruang chat guru (G6).
  void _openChatRoom(String ticketCode) {
    context.push(
      '${AppRoutes.teacherChatRoom}?kode=${Uri.encodeComponent(ticketCode)}',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundMint,
      body: SafeArea(
        bottom: false,
        child: _buildBeranda(),
      ),
      bottomNavigationBar: const AppBottomNav(
        currentIndex: 0,
        items: AppBottomNav.teacherItems,
      ),
    );
  }

  Widget _buildBeranda() {
    if (_controller.isLoading &&
        _controller.queue.isEmpty &&
        _controller.threads.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_controller.errorMessage != null &&
        _controller.queue.isEmpty &&
        _controller.threads.isEmpty) {
      return _buildErrorState();
    }

    return RefreshIndicator(
      onRefresh: _controller.refresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.side,
          AppSpacing.s16,
          AppSpacing.side,
          AppSpacing.s24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _buildGreeting(),
            if (_controller.errorMessage != null) ...<Widget>[
              const SizedBox(height: AppSpacing.s12),
              Text(
                _controller.errorMessage!,
                style: AppTextStyles.small.copyWith(color: AppColors.danger),
              ),
            ],
            const SizedBox(height: AppSpacing.s24),
            _buildStats(),
            const SizedBox(height: AppSpacing.s24),
            Text('Perlu ditindaklanjuti', style: AppTextStyles.h2),
            const SizedBox(height: AppSpacing.s12),
            if (_controller.queue.isEmpty)
              _buildEmptyQueue()
            else
              for (final Report report in _controller.queue) ...<Widget>[
                TeacherReportCard(
                  ticketCode: report.ticketCode,
                  title: report.title.isEmpty
                      ? report.category.label
                      : report.title,
                  dateLabel: _dateLabel(report.createdAt),
                  timeLabel: _timeLabel(report.createdAt),
                  source: report.displayStudentName.isEmpty
                      ? 'Siswa Anonim'
                      : report.displayStudentName,
                  status: _reportStatus(report),
                  isAnonymous: report.isStudentAnonymous,
                  onTap: () => _openReportDetail(report.ticketCode),
                ),
                const SizedBox(height: AppSpacing.s12),
              ],
            const SizedBox(height: AppSpacing.s12),
            Text('Chat perlu dibalas', style: AppTextStyles.h2),
            const SizedBox(height: AppSpacing.s4),
            Text(
              'Percakapan Chat Langsung yang belum ada guru yang menangani.',
              style: AppTextStyles.small.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.s12),
            if (_controller.chatQueue.isEmpty)
              _buildEmptyChatQueue()
            else
              for (final TeacherThreadSummary thread
                  in _controller.chatQueue) ...<Widget>[
                TeacherMessageRow(
                  ticketCode: thread.ticketCode,
                  preview: thread.lastMessagePreview ?? thread.report.title,
                  timeLabel: _timeLabel(
                    thread.lastMessageAt ?? thread.report.createdAt,
                  ),
                  unreadCount: thread.unreadCount,
                  onTap: () => _openChatRoom(thread.ticketCode),
                ),
                const SizedBox(height: AppSpacing.s12),
              ],
            const SizedBox(height: AppSpacing.s12),
            Text('Pesan belum dibaca', style: AppTextStyles.h2),
            const SizedBox(height: AppSpacing.s12),
            if (_controller.unreadThreads.isEmpty)
              _buildEmptyMessages()
            else
              for (final TeacherThreadSummary thread
                  in _controller.unreadThreads) ...<Widget>[
                TeacherMessageRow(
                  ticketCode: thread.ticketCode,
                  preview: thread.lastMessagePreview ?? thread.report.title,
                  timeLabel: _timeLabel(
                    thread.lastMessageAt ?? thread.report.createdAt,
                  ),
                  unreadCount: thread.unreadCount,
                  onTap: () => _openChatRoom(thread.ticketCode),
                ),
                const SizedBox(height: AppSpacing.s12),
              ],
            const SizedBox(height: AppSpacing.s8),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyQueue() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: const Color(0xFFE6EAF0)),
      ),
      child: Text(
        'Tidak ada laporan baru yang perlu ditindaklanjuti.',
        style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
      ),
    );
  }

  Widget _buildEmptyChatQueue() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: const Color(0xFFE6EAF0)),
      ),
      child: Text(
        'Tidak ada chat baru yang perlu dibalas.',
        style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
      ),
    );
  }

  Widget _buildEmptyMessages() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: const Color(0xFFE6EAF0)),
      ),
      child: Text(
        'Belum ada percakapan yang perlu dibalas.',
        style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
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
            Text('Gagal memuat data', style: AppTextStyles.h2),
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

  Widget _buildGreeting() {
    final String displayName = _greetingName();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F0F9),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Selamat pagi, $displayName', style: AppTextStyles.h1),
          const SizedBox(height: AppSpacing.s4),
          Text(_todayLabel(), style: AppTextStyles.body),
        ],
      ),
    );
  }

  Widget _buildStats() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: TeacherStatCard(
            value: '${_controller.newReportCount}',
            label: 'Laporan Baru',
          ),
        ),
        const SizedBox(width: AppSpacing.s12),
        Expanded(
          child: TeacherStatCard(
            value: '${_controller.inProgressCount}',
            label: 'Sedang Diproses',
          ),
        ),
        const SizedBox(width: AppSpacing.s12),
        Expanded(
          child: TeacherStatCard(
            value: '${_controller.resolvedThisMonthCount}',
            label: 'Selesai Bulan Ini',
          ),
        ),
      ],
    );
  }

  /// Pemetaan status database ke badge visual prototype.
  ///
  /// Dengan model baru, tiket yang diklaim tetap berstatus `open`, jadi
  /// badge "Diproses" juga ditentukan dari `isClaimed`.
  TeacherReportStatus _reportStatus(Report report) {
    if (report.status.isFinished) return TeacherReportStatus.selesai;
    if (report.isClaimed || report.status == ReportStatus.inProgress) {
      return TeacherReportStatus.diproses;
    }
    return TeacherReportStatus.baru;
  }

  /// Nama sapaan: gelar depan + nama belakang, gelar akademik dibuang.
  /// Contoh: "Andi Prasetyo, S.Pd." -> "Andi Prasetyo".
  String _greetingName() {
    final String raw = widget.name?.trim() ?? '';
    if (raw.isEmpty) return 'Guru';
    final List<String> parts = raw
        .split(',')
        .first
        .trim()
        .split(RegExp(r'\s+'))
        .where((String part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'Guru';
    if (parts.length == 1) return parts.first;
    return '${parts.first} ${parts.last}';
  }

  String _todayLabel() {
    const List<String> days = <String>[
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    const List<String> months = <String>[
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    final DateTime now = DateTime.now();
    return '${days[now.weekday - 1]}, ${now.day} ${months[now.month - 1]} ${now.year}';
  }

  /// Label tanggal: "12 Nov 2025".
  String _dateLabel(DateTime value) {
    const List<String> months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final DateTime date = value.toLocal();
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  /// Label waktu: "HH:MM".
  String _timeLabel(DateTime value) {
    final DateTime date = value.toLocal();
    final String hh = date.hour.toString().padLeft(2, '0');
    final String mm = date.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }
}
