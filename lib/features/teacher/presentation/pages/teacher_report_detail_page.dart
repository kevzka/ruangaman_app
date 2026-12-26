import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/di/report_scope.dart';
import '../../../../app/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../features/reports/domain/entities/report.dart';
import '../../../../features/reports/domain/entities/report_evidence.dart';
import '../../../../features/reports/domain/repositories/report_repository.dart';
import '../../../../shared/widgets/bottom_nav.dart';
import '../state/teacher_report_detail_controller.dart';
import '../widgets/teacher_report_detail_widgets.dart';
import '../widgets/teacher_report_evidence_image.dart';

/// Halaman "Detail Laporan" untuk akun guru (G4).
///
/// Sumber desain: Figma `antiBully` -> `14 Prototype Guru BK` ->
/// frame `G4` (`16:631`, 360 x 860) dan `G4PROSES` (`16:633`),
/// serta frame `OVUBAH` (`16:643`) untuk bottom sheet "Ubah status laporan".
///
/// Isi halaman:
/// - Header: tombol kembali, kode tiket, dan menu.
/// - Kartu status: label "Status saat ini" + badge status aktif.
/// - Tombol outline "Ubah Status" -> bottom sheet pilihan status.
/// - Kartu "Detail laporan": jenis kejadian, lokasi, waktu, pelapor.
/// - Kartu "Kronologi singkat".
/// - Kartu "Bukti".
/// - Field "Catatan internal (tidak terlihat siswa)".
/// - Banner perubahan status (muncul pada state `G4PROSES`).
/// - CTA "Buka Chat" -> ruang chat guru (G6).
///
/// Data laporan dan status berasal dari Supabase (view bermasking
/// `reports_masked` + RPC `teacher_update_report_status`).
///
/// Kartu "Bukti" punya beberapa pesan berbeda (Bahasa Indonesia):
/// - Ada berkas: daftar berkas yang bisa diunduh — termasuk untuk laporan
///   yang BELUM diklaim, karena semua guru boleh membaca bukti tiket yang
///   belum diklaim (migration `teacher_evidence_unclaimed_read`).
/// - Query gagal: pesan error + tombol "Coba lagi".
/// - Belum diklaim + metadata "Bukti: Dilampirkan" tanpa berkas: berkas
///   tidak tercatat di `report_evidence` (bukan disensor RLS).
/// - Diklaim guru lain: berkas hanya terlihat guru yang menangani.
/// - Diklaim oleh sendiri tapi tetap kosong: benar-benar laporan lama
///   (metadata tanpa berkas di `report_evidence`).
class TeacherReportDetailPage extends StatefulWidget {
  const TeacherReportDetailPage({super.key, required this.ticketCode});

  /// Kode tiket laporan yang dibuka.
  final String ticketCode;

  @override
  State<TeacherReportDetailPage> createState() =>
      _TeacherReportDetailPageState();
}

class _TeacherReportDetailPageState extends State<TeacherReportDetailPage> {
  late final TeacherReportDetailController _controller;
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _controller = TeacherReportDetailController(
      ReportScope.read(context).repository,
    );
    _controller.addListener(_onChanged);
    _noteController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    _controller.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    await _controller.start(ticketCode: widget.ticketCode);
  }

  void _openChat() {
    context.push(
      '${AppRoutes.teacherChatRoom}'
      '?kode=${Uri.encodeComponent(widget.ticketCode)}',
    );
  }

  void _openStatusSheet() {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: AppColors.backgroundSoft,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.card),
        ),
      ),
      builder: (BuildContext sheetContext) {
        return AnimatedBuilder(
          animation: _controller,
          builder: (BuildContext context, Widget? child) {
            return SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.s24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text('Ubah status laporan', style: AppTextStyles.h2),
                    const SizedBox(height: AppSpacing.s8),
                    Text(
                      'Status yang kamu pilih akan langsung terlihat oleh '
                      'siswa di chat dan halaman status tiket.',
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    SizedBox(
                      height: 48,
                      child: FilledButton(
                        onPressed: _controller.isSavingStatus
                            ? null
                            : () async {
                                final bool ok = await _controller.saveStatus();
                                if (!sheetContext.mounted) return;
                                if (ok) {
                                  Navigator.of(sheetContext).pop();
                                }
                              },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppRadius.bigButton,
                            ),
                          ),
                        ),
                        child: _controller.isSavingStatus
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.white,
                                ),
                              )
                            : const Text('Simpan', style: AppTextStyles.button),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s8),
                    TextButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        minimumSize: const Size(44, 44),
                      ),
                      child: const Text('Batal'),
                    ),
                    const SizedBox(height: AppSpacing.s16),
                    ReportStatusOption(
                      label: ReportStatus.open.label,
                      selected: _controller.pendingStatus == ReportStatus.open,
                      onTap: () {
                        _controller.selectPendingStatus(ReportStatus.open);
                      },
                    ),
                    const SizedBox(height: AppSpacing.s12),
                    ReportStatusOption(
                      label: ReportStatus.inProgress.label,
                      selected:
                          _controller.pendingStatus == ReportStatus.inProgress,
                      onTap: () {
                        _controller.selectPendingStatus(
                          ReportStatus.inProgress,
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.s12),
                    ReportStatusOption(
                      label: ReportStatus.resolved.label,
                      selected: _controller.pendingStatus.isFinished,
                      onTap: () {
                        _controller.selectPendingStatus(ReportStatus.resolved);
                      },
                    ),
                    if (_controller.errorMessage != null) ...<Widget>[
                      const SizedBox(height: AppSpacing.s16),
                      Text(
                        _controller.errorMessage!,
                        style: AppTextStyles.small.copyWith(
                          color: AppColors.danger,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openMenu() {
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.chat_bubble_outline_rounded),
                title: const Text('Buka Chat'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _openChat();
                },
              ),
              ListTile(
                leading: const Icon(Icons.copy_rounded),
                title: const Text('Salin kode tiket'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  Clipboard.setData(ClipboardData(text: widget.ticketCode));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Kode tiket disalin.')),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.close_rounded),
                title: const Text('Batal'),
                onTap: () => Navigator.of(sheetContext).pop(),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final Report? report = _controller.report;

    return Scaffold(
      backgroundColor: AppColors.backgroundMint,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            _buildHeader(),
            Expanded(child: _buildBody(report)),
          ],
        ),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (report != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.side,
                AppSpacing.s8,
                AppSpacing.side,
                AppSpacing.s8,
              ),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: _openChat,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.bigButton),
                    ),
                  ),
                  child: const Text('Buka Chat', style: AppTextStyles.button),
                ),
              ),
            ),
          const AppBottomNav(
            currentIndex: 1, // Laporan
            items: AppBottomNav.teacherItems,
          ),
        ],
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
          _headerIconButton(
            icon: Icons.chevron_left_rounded,
            onTap: () => context.pop(),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Text(
              widget.ticketCode,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.h3.copyWith(fontSize: 18),
            ),
          ),
          _headerIconButton(icon: Icons.more_vert_rounded, onTap: _openMenu),
        ],
      ),
    );
  }

  Widget _headerIconButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xFFF1F3F6),
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Icon(icon, color: AppColors.text, size: 22),
      ),
    );
  }

  Widget _buildBody(Report? report) {
    if (_controller.isLoading && report == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (report == null) {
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
              Text('Laporan tidak ditemukan', style: AppTextStyles.h2),
              const SizedBox(height: AppSpacing.s8),
              Text(
                _controller.errorMessage ??
                    'Laporan sudah ditangani guru lain atau tidak tersedia.',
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
                  onPressed: _load,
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.side,
        AppSpacing.s16,
        AppSpacing.side,
        AppSpacing.s24,
      ),
      children: <Widget>[
        _buildStatusCard(report),
        const SizedBox(height: AppSpacing.s12),
        _buildChangeStatusButton(),
        const SizedBox(height: AppSpacing.s16),
        _buildDetailsCard(report),
        const SizedBox(height: AppSpacing.s12),
        _buildNarrativeCard(report),
        const SizedBox(height: AppSpacing.s12),
        _buildEvidenceCard(report),
        const SizedBox(height: AppSpacing.s16),
        _buildInternalNote(),
        if (_controller.statusNotice != null) ...<Widget>[
          const SizedBox(height: AppSpacing.s12),
          ReportNoticeBanner(message: _controller.statusNotice!),
        ],
        if (_controller.errorMessage != null) ...<Widget>[
          const SizedBox(height: AppSpacing.s12),
          Text(
            _controller.errorMessage!,
            style: AppTextStyles.small.copyWith(color: AppColors.danger),
          ),
        ],
      ],
    );
  }

  Widget _buildStatusCard(Report report) {
    return ReportDetailCard(
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              'Status saat ini',
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondary,
                fontSize: 15,
              ),
            ),
          ),
          ReportStatusBadge(
            label: report.displayStatusLabel,
            backgroundColor: _statusBackground(report),
            foregroundColor: AppColors.white,
          ),
        ],
      ),
    );
  }

  Widget _buildChangeStatusButton() {
    return Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton(
        onPressed: _openStatusSheet,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary, width: 1.5),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s24,
            vertical: AppSpacing.s12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
        ),
        child: const Text('Ubah Status', style: AppTextStyles.link),
      ),
    );
  }

  Widget _buildDetailsCard(Report report) {
    final String reporter = report.isStudentAnonymous
        ? 'Anonim'
        : (report.displayStudentName.isEmpty
              ? 'Anonim'
              : report.displayStudentName);

    return ReportDetailCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Detail laporan', style: AppTextStyles.h3),
          const SizedBox(height: AppSpacing.s8),
          ReportDetailRow(
            label: 'Jenis kejadian',
            value: report.category.label,
          ),
          ReportDetailRow(
            label: 'Lokasi',
            value: _controller.locationLabel.isEmpty
                ? 'Tidak dicatat'
                : _controller.locationLabel,
          ),
          ReportDetailRow(
            label: 'Waktu',
            value: _controller.occurredAtLabel.isEmpty
                ? _formatDate(report.createdAt)
                : _controller.occurredAtLabel,
          ),
          ReportDetailRow(label: 'Pelapor', value: reporter),
        ],
      ),
    );
  }

  Widget _buildNarrativeCard(Report report) {
    final String narrative = _narrativeOf(report);
    return ReportDetailCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Kronologi singkat', style: AppTextStyles.h3),
          const SizedBox(height: AppSpacing.s8),
          Text(
            narrative.isEmpty
                ? 'Tidak ada kronologi pada laporan ini.'
                : narrative,
            style: AppTextStyles.body.copyWith(fontSize: 15, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildEvidenceCard(Report report) {
    final List<ReportEvidence> evidences = _controller.evidences;
    final String? evidenceError = _controller.evidenceError;
    final bool hasMetadataEvidence =
        _controller.evidenceLabel.toLowerCase() == 'dilampirkan';

    return ReportDetailCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            evidences.isNotEmpty
                ? 'Bukti (${evidences.length} berkas)'
                : 'Bukti',
            style: AppTextStyles.h3,
          ),
          const SizedBox(height: AppSpacing.s12),
          if (evidences.isNotEmpty)
            if (evidences.first.isImage)
              TeacherReportEvidenceImage(
                key: ValueKey<String>(evidences.first.id),
                evidence: evidences.first,
                createSignedUrl: _controller.downloadUrl,
              )
            else
              EvidenceFileTile(
                fileName: evidences.first.fileName,
                subtitle: evidences.first.sizeLabel,
                onTap: () => _downloadEvidence(evidences.first),
              )
          else if (evidenceError != null) ...<Widget>[
            Text(
              'Gagal memuat daftar bukti: $evidenceError',
              style: AppTextStyles.small.copyWith(color: AppColors.danger),
            ),
            const SizedBox(height: AppSpacing.s8),
            TextButton(
              onPressed: _controller.retryEvidence,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primary,
                minimumSize: const Size(44, 44),
              ),
              child: const Text('Coba lagi'),
            ),
          ] else if (hasMetadataEvidence && !report.isClaimed)
            // Belum diklaim: guru boleh membaca semua bukti tiket yang
            // belum diklaim, jadi daftar kosong berarti berkasnya memang
            // tidak tercatat (bukan disensor RLS).
            Text(
              'Bukti tercatat dilampirkan, tetapi berkasnya tidak '
              'ditemukan pada laporan ini.',
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondary,
              ),
            )
          else if (hasMetadataEvidence && !_controller.isAssignedToMe)
            Text(
              'Berkas bukti hanya dapat dilihat guru yang menangani '
              'laporan ini.',
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondary,
              ),
            )
          else if (hasMetadataEvidence)
            Text(
              'Bukti tercatat dilampirkan, tetapi berkasnya tidak dapat '
              'ditampilkan (laporan lama).',
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondary,
              ),
            )
          else
            Text(
              'Tidak ada berkas bukti yang dilampirkan.',
              style: AppTextStyles.body.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
        ],
      ),
    );
  }

  /// Menyiapkan signed URL dari repository lalu membukanya (unduh bukti).
  Future<void> _downloadEvidence(ReportEvidence evidence) async {
    final ReportResult<String> result = await _controller.downloadUrl(evidence);
    if (!mounted) return;

    if (!result.isSuccess || result.data == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.errorMessage ?? 'Gagal menyiapkan tautan unduhan bukti.',
          ),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    try {
      final bool launched = await launchUrl(
        Uri.parse(result.data!),
        mode: LaunchMode.externalApplication,
        webOnlyWindowName: '_blank',
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak dapat membuka tautan unduhan.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak dapat membuka tautan unduhan.')),
        );
      }
    }
  }

  Widget _buildInternalNote() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Catatan internal (tidak terlihat siswa)',
          style: AppTextStyles.h3,
        ),
        const SizedBox(height: AppSpacing.s8),
        TextField(
          controller: _noteController,
          minLines: 2,
          maxLines: 4,
          onChanged: _controller.setInternalNote,
          style: AppTextStyles.body,
          decoration: const InputDecoration(
            hintText: 'Tulis sesukamu, tidak perlu lengkap.',
          ),
        ),
        const SizedBox(height: AppSpacing.s8),
        Text(
          'Hanya guru yang dapat membaca catatan ini.',
          style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }

  /// Mengambil kronologi dari deskripsi laporan (metadata dipisah `---`).
  String _narrativeOf(Report report) {
    final String description = report.description;
    final int separator = description.indexOf('---');
    final String narrative = separator < 0
        ? description.trim()
        : description.substring(0, separator).trim();
    return narrative;
  }

  Color _statusBackground(Report report) {
    if (report.status.isFinished) return AppColors.secondary;
    if (report.isClaimed || report.status == ReportStatus.inProgress) {
      return AppColors.warning;
    }
    return const Color(0xFF5B7DA6);
  }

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
