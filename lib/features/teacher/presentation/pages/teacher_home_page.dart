import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/auth_scope.dart';
import '../../../../app/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/bottom_nav.dart';
import '../widgets/teacher_message_row.dart';
import '../widgets/teacher_report_card.dart';
import '../widgets/teacher_stat_card.dart';

/// Beranda Guru.
/// Sumber desain: Figma `antiBully` -> prototype Guru (frame `G2`) -> `G2` (360 x 917).
///
/// Catatan: halaman ini masih UI-first. Data statistik, daftar laporan, dan
/// pesan belum dibaca masih berupa data contoh dan belum tersambung ke
/// database.
class TeacherHomePage extends StatefulWidget {
  const TeacherHomePage({super.key, this.name, this.phone});

  final String? name;
  final String? phone;

  @override
  State<TeacherHomePage> createState() => _TeacherHomePageState();
}

class _TeacherHomePageState extends State<TeacherHomePage> {
  int _tabIndex = 0;

  static final List<TeacherReportCard> _dummyReports = <TeacherReportCard>[
    TeacherReportCard(
      ticketCode: 'RA-7K4Q-92XM',
      title: 'Perundungan Verbal',
      dateLabel: '12 Nov 2025',
      timeLabel: '09:15',
      source: 'Kelas 9B',
      status: TeacherReportStatus.baru,
    ),
    TeacherReportCard(
      ticketCode: 'RA-3M8P-71QD',
      title: 'Cyberbullying',
      dateLabel: '12 Nov 2025',
      timeLabel: '08:02',
      source: 'Media Sosial',
      status: TeacherReportStatus.baru,
    ),
    TeacherReportCard(
      ticketCode: 'RA-9XZ4-2BTR',
      title: 'Perundungan Fisik',
      dateLabel: '11 Nov 2025',
      timeLabel: '13:40',
      source: 'Toilet',
      status: TeacherReportStatus.diproses,
    ),
  ];

  static final List<TeacherMessageRow> _dummyMessages = <TeacherMessageRow>[
    TeacherMessageRow(
      ticketCode: 'RA-7K4Q-92XM',
      preview: 'Terima kasih Bu, boleh saya cerita lagi?',
      timeLabel: '09:42',
      unreadCount: 2,
    ),
    TeacherMessageRow(
      ticketCode: 'RA-5JH2-8LNW',
      preview: 'Bu, saya tidak tahu harus Tell siapa.',
      timeLabel: '08:55',
      unreadCount: 2,
    ),
  ];

  Future<void> _signOut() async {
    await AuthScope.read(context).signOut();
    if (!mounted) return;
    context.go(AppRoutes.role);
  }

  void _openChatRoom(String ticketCode) {
    context.push(
      '${AppRoutes.teacherChatRoom}?kode=$ticketCode',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundMint,
      body: SafeArea(
        bottom: false,
        child: _tabIndex == 0 ? _buildBeranda() : _buildComingSoon(),
      ),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _tabIndex,
        onSelected: (int index) => setState(() => _tabIndex = index),
        items: AppBottomNav.teacherItems,
      ),
    );
  }

  Widget _buildBeranda() {
    return SingleChildScrollView(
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
          const SizedBox(height: AppSpacing.s24),
          _buildStats(),
          const SizedBox(height: AppSpacing.s24),
          Text('Perlu ditindaklanjuti', style: AppTextStyles.h2),
          const SizedBox(height: AppSpacing.s12),
          for (final TeacherReportCard report in _dummyReports) ...<Widget>[
            TeacherReportCard(
              ticketCode: report.ticketCode,
              title: report.title,
              dateLabel: report.dateLabel,
              timeLabel: report.timeLabel,
              source: report.source,
              status: report.status,
              onTap: () => _openChatRoom(report.ticketCode),
            ),
            const SizedBox(height: AppSpacing.s12),
          ],
          const SizedBox(height: AppSpacing.s12),
          Text('Pesan belum dibaca', style: AppTextStyles.h2),
          const SizedBox(height: AppSpacing.s12),
          for (final TeacherMessageRow message in _dummyMessages) ...<Widget>[
            TeacherMessageRow(
              ticketCode: message.ticketCode,
              preview: message.preview,
              timeLabel: message.timeLabel,
              unreadCount: message.unreadCount,
              onTap: () => _openChatRoom(message.ticketCode),
            ),
            const SizedBox(height: AppSpacing.s12),
          ],
          const SizedBox(height: AppSpacing.s8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _signOut,
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text('Keluar'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textSecondary,
                textStyle: AppTextStyles.small.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGreeting() {
    final String displayName = _greetingName();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: TeacherPalette.heroBackground,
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
          child: TeacherStatCard(value: '8', label: 'Laporan Baru'),
        ),
        const SizedBox(width: AppSpacing.s12),
        Expanded(
          child: TeacherStatCard(value: '5', label: 'Sedang Diproses'),
        ),
        const SizedBox(width: AppSpacing.s12),
        Expanded(
          child: TeacherStatCard(value: '12', label: 'Selesai Bulan Ini'),
        ),
      ],
    );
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

  Widget _buildComingSoon() {
    const List<String> labels = <String>['Laporan', 'Pesan', 'Profil'];
    final String label = labels[_tabIndex - 1];
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(label, style: AppTextStyles.h2),
            const SizedBox(height: AppSpacing.s8),
            Text(
              'Halaman ini sedang dikerjakan. Kembali ke Beranda untuk '
              'melihat menu utama.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
