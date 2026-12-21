import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/report_scope.dart';
import '../../../../app/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../features/reports/domain/entities/report.dart';
import '../../../../shared/widgets/bottom_nav.dart';
import '../state/student_ticket_status_controller.dart';
import '../widgets/ticket_status_widgets.dart';

/// Halaman "Cek Status Tiket" untuk akun siswa (S4).
///
/// Sumber desain: Figma `antiBully` -> `13 Prototype Student App`
/// -> frame `S4 NF - Cek Status Tiket (Tidak Ditemukan)` (`14:402`, 360 x 800)
/// dan `S4 D - Cek Status Tiket (Ditemukan)` (`14:404`, 360 x 800).
///
/// Dua state tampilan:
/// - **Tidak ditemukan** (S4 NF): input kode tiket + tombol "Cek", ilustrasi
///   tanda tanya, judul "Kode tidak ditemukan", dan link "Mulai chat baru".
/// - **Ditemukan** (S4 D): kartu ringkasan laporan (kode, kategori, waktu,
///   badge status), kartu "Riwayat laporan" bertimeline, dan CTA
///   "Lanjutkan Chat".
///
/// Data diambil dari view bermasking `reports_masked` sehingga identitas asli
/// pelapor tidak pernah masuk ke perangkat.
class StudentTicketStatusPage extends StatefulWidget {
  const StudentTicketStatusPage({super.key});

  @override
  State<StudentTicketStatusPage> createState() =>
      _StudentTicketStatusPageState();
}

class _StudentTicketStatusPageState extends State<StudentTicketStatusPage> {
  final TextEditingController _ticketController = TextEditingController();

  late final StudentTicketStatusController _controller;

  @override
  void initState() {
    super.initState();
    _controller = StudentTicketStatusController(
      ReportScope.read(context).repository,
    );
    _controller.addListener(_onChanged);
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    _controller.dispose();
    _ticketController.dispose();
    super.dispose();
  }

  Future<void> _checkTicket() async {
    await _controller.check(_ticketController.text);
  }

  void _startNewChat() {
    context.push('${AppRoutes.studentChatRoom}?baru=1');
  }

  void _continueChat() {
    final Report? report = _controller.report;
    if (report == null) return;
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
        currentIndex: null, // Laporan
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
      child: Row(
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
          Text(
            'Cek Status Tiket',
            style: AppTextStyles.h3.copyWith(fontSize: 18),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.side,
        AppSpacing.s16,
        AppSpacing.side,
        AppSpacing.s24,
      ),
      children: <Widget>[
        _buildSearchField(),
        const SizedBox(height: AppSpacing.s24),
        if (_controller.isFound) ..._buildFoundState(),
        if (_controller.isNotFound) ..._buildNotFoundState(),
        if (_controller.state == TicketStatusState.error) ..._buildErrorState(),
      ],
    );
  }

  Widget _buildSearchField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('Masukkan kode tiket', style: AppTextStyles.label),
        const SizedBox(height: AppSpacing.s8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: SizedBox(
                height: 48,
                child: TextField(
                  controller: _ticketController,
                  enabled: !_controller.isLoading,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _checkTicket(),
                  onChanged: (_) => _controller.reset(),
                  style: AppTextStyles.body,
                  decoration: const InputDecoration(
                    hintText: 'RA-0000-0000',
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: AppSpacing.s16,
                      vertical: AppSpacing.s12,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.s8),
            SizedBox(
              width: 88,
              height: 48,
              child: FilledButton(
                onPressed: _controller.isLoading ? null : _checkTicket,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF47637F),
                  disabledBackgroundColor: const Color(0xFF9AAAB9),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.card),
                  ),
                ),
                child: _controller.isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.white,
                        ),
                      )
                    : const Text('Cek', style: AppTextStyles.button),
              ),
            ),
          ],
        ),
      ],
    );
  }

  List<Widget> _buildNotFoundState() {
    return <Widget>[
      Center(
        child: Container(
          width: 88,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(AppRadius.bigButton),
          ),
          child: const Icon(
            Icons.help_outline_rounded,
            color: Color(0xFF3E6A99),
            size: 30,
          ),
        ),
      ),
      const SizedBox(height: AppSpacing.s16),
      Text(
        'Kode tidak ditemukan',
        textAlign: TextAlign.center,
        style: AppTextStyles.h2,
      ),
      const SizedBox(height: AppSpacing.s12),
      Text(
        'Periksa kembali kode tiketmu. Kode dimulai dari "RA-" dan terdiri '
        'dari 10 karakter.',
        textAlign: TextAlign.center,
        style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
      ),
      const SizedBox(height: AppSpacing.s24),
      Center(
        child: TextButton(
          onPressed: _startNewChat,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primary,
            minimumSize: const Size(44, 44),
          ),
          child: const Text('Mulai chat baru'),
        ),
      ),
    ];
  }

  List<Widget> _buildErrorState() {
    return <Widget>[
      const Icon(
        Icons.cloud_off_rounded,
        color: AppColors.textSecondary,
        size: 40,
      ),
      const SizedBox(height: AppSpacing.s16),
      Text(
        _controller.searchedCode == null
            ? 'Kode tiket belum diisi'
            : 'Gagal memeriksa kode tiket',
        textAlign: TextAlign.center,
        style: AppTextStyles.h2,
      ),
      const SizedBox(height: AppSpacing.s8),
      Text(
        _controller.errorMessage ??
            'Periksa koneksi internetmu lalu coba lagi.',
        textAlign: TextAlign.center,
        style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
      ),
      if (_controller.searchedCode != null) ...<Widget>[
        const SizedBox(height: AppSpacing.s24),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: _controller.isLoading ? null : _checkTicket,
            child: const Text('Coba lagi'),
          ),
        ),
      ],
    ];
  }

  List<Widget> _buildFoundState() {
    final Report report = _controller.report!;
    return <Widget>[
      TicketSummaryCard(
        ticketCode: report.ticketCode,
        categoryLabel: report.category.label,
        dateLabel: _formatDate(report.createdAt),
        statusLabel: report.displayStatusLabel,
        statusColor: _statusColor(report),
      ),
      const SizedBox(height: AppSpacing.s16),
      ReportTimelineCard(entries: _timelineEntries(report)),
      const SizedBox(height: AppSpacing.s24),
      SizedBox(
        width: double.infinity,
        height: 48,
        child: FilledButton(
          onPressed: _continueChat,
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF47637F),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
          ),
          child: const Text('Lanjutkan Chat', style: AppTextStyles.button),
        ),
      ),
    ];
  }

  /// Menyusun timeline riwayat laporan dari status laporan dan waktunya.
  List<ReportTimelineEntry> _timelineEntries(Report report) {
    final List<ReportTimelineEntry> entries = <ReportTimelineEntry>[
      ReportTimelineEntry(
        title: 'Laporan dikirim',
        dateLabel: _formatDate(report.createdAt),
        color: const Color(0xFF4E9E7F),
      ),
    ];

    if (report.isHandled) {
      entries.add(
        ReportTimelineEntry(
          title: 'Diproses guru',
          dateLabel: _formatDate(
            report.claimedAt ?? report.updatedAt ?? report.createdAt,
          ),
          color: AppColors.warning,
        ),
      );
    }

    if (report.status.isFinished) {
      entries.add(
        ReportTimelineEntry(
          title: 'Selesai',
          dateLabel: _formatDate(
            report.resolvedAt ?? report.updatedAt ?? report.createdAt,
          ),
          color: AppColors.secondary,
        ),
      );
    } else {
      entries.add(
        const ReportTimelineEntry(
          title: 'Selesai',
          dateLabel: 'Menunggu tindak lanjut',
          color: AppColors.border,
          isPending: true,
        ),
      );
    }

    return entries;
  }

  Color _statusColor(Report report) {
    if (report.status.isFinished) return AppColors.secondary;
    if (report.isClaimed || report.status == ReportStatus.inProgress) {
      return AppColors.warning;
    }
    return AppColors.primary;
  }

  /// Format tanggal ringkas: "12 Nov 2025, 09:15".
  String _formatDate(DateTime value) {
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
    final String hh = date.hour.toString().padLeft(2, '0');
    final String mm = date.minute.toString().padLeft(2, '0');
    return '${date.day} ${months[date.month - 1]} ${date.year}, $hh:$mm';
  }
}
