import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/report_scope.dart';
import '../../../../app/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../features/reports/domain/entities/report.dart';
import '../../../../shared/widgets/bottom_nav.dart';
import '../state/student_report_list_controller.dart';
import '../widgets/student_report_card.dart';
import '../widgets/student_ticket_status_found_content.dart';

/// Halaman "Laporan Saya" untuk akun siswa.
///
/// Sumber desain: Figma `antiBully` -> `13 Prototype Student App`
/// -> frame `Laporan Saya` (`30:81`, 360 x 800).
///
/// Isi halaman:
/// - Header "Laporan Saya" dengan jumlah laporan yang dikirim.
/// - Daftar kartu laporan: judul, badge status, kode tiket, dan pesan sistem
///   status terakhir.
/// - Blok informasi "Butuh bantuan?".
///
/// Data diambil dari view bermasking `reports_masked` sehingga identitas asli
/// pelapor tidak pernah masuk ke perangkat, dan diperbarui realtime lewat
/// Supabase channel `reports-live`.
class StudentReportListPage extends StatefulWidget {
  const StudentReportListPage({super.key});

  @override
  State<StudentReportListPage> createState() => _StudentReportListPageState();
}

class _StudentReportListPageState extends State<StudentReportListPage> {
  late final StudentReportListController _controller;
  final TextEditingController _searchController = TextEditingController();
  Report? _selectedReport;

  @override
  void initState() {
    super.initState();
    _controller = StudentReportListController(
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

  /// Menampilkan detail status laporan yang dipilih.
  void _openReport(Report report) {
    setState(() => _selectedReport = report);
  }

  void _continueChat(Report report) {
    context.push(
      '${AppRoutes.studentChatRoom}'
      '?kode=${Uri.encodeComponent(report.ticketCode)}'
      '&id=${Uri.encodeComponent(report.id)}',
    );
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
        currentIndex: 1, // Laporan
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
          Text('Laporan Saya', style: AppTextStyles.h3.copyWith(fontSize: 18)),
          const SizedBox(height: 2),
          Text(
            '${_controller.reportCount} laporan yang kamu kirim',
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

    final Report? selectedReport = _selectedReport;
    if (selectedReport != null) {
      return _buildSelectedReport(selectedReport);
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
          if (_controller.reportCount == 0)
            _buildEmptyState()
          else if (reports.isEmpty)
            _buildNoMatchingReports()
          else ...<Widget>[
            for (final Report report in reports) ...<Widget>[
              StudentReportCard(
                title: report.title,
                ticketCode: report.ticketCode,
                statusLabel: report.displayStatusLabel,
                statusMessage: _statusMessage(report),
                origin: report.origin,
                onTap: () => _openReport(report),
              ),
              const SizedBox(height: AppSpacing.s12),
            ],
            const SizedBox(height: AppSpacing.s4),
            const StudentReportHelpCard(),
          ],
        ],
      ),
    );
  }

  Widget _buildSelectedReport(Report report) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.side,
        AppSpacing.s16,
        AppSpacing.side,
        AppSpacing.s24,
      ),
      children: <Widget>[
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() => _selectedReport = null),
            icon: const Icon(Icons.chevron_left_rounded),
            label: const Text('Kembali ke daftar laporan'),
          ),
        ),
        const SizedBox(height: AppSpacing.s8),
        StudentTicketStatusFoundContent(
          report: report,
          onContinueChat: () => _continueChat(report),
        ),
      ],
    );
  }

  Widget _buildFilterRow() {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: <Widget>[
          for (final StudentReportFilter filter
              in StudentReportFilter.values) ...<Widget>[
            _StudentFilterChip(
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

  /// Pesan sistem yang menjelaskan status terakhir sebuah laporan.
  String _statusMessage(Report report) {
    if (report.status.isFinished) {
      return 'Status laporan diubah menjadi Selesai.';
    }
    if (report.isClaimed || report.status == ReportStatus.inProgress) {
      return 'Guru sudah menangani laporanmu.';
    }
    return 'Laporan baru dikirim, menunggu ditinjau.';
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
              Icons.description_outlined,
              color: Color(0xFF3E6A99),
              size: 40,
            ),
          ),
          const SizedBox(height: AppSpacing.s24),
          Text('Belum ada laporan', style: AppTextStyles.h2),
          const SizedBox(height: AppSpacing.s8),
          Text(
            'Laporan yang kamu kirim akan muncul di sini beserta '
            'perkembangan penanganannya.',
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildNoMatchingReports() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s32),
      child: Text(
        'Tidak ada laporan yang cocok dengan pencarian atau filter.',
        textAlign: TextAlign.center,
        style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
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
          Text('Gagal memuat laporan', style: AppTextStyles.h2),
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
}

class _StudentFilterChip extends StatelessWidget {
  const _StudentFilterChip({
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
