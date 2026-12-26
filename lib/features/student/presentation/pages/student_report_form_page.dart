import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/di/report_scope.dart';
import '../../../../app/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../features/reports/data/services/evidence_uploader.dart';
import '../../../../features/reports/domain/entities/report_evidence.dart';
import '../../../../features/reports/domain/entities/report.dart';
import '../../../../features/reports/domain/repositories/report_repository.dart';
import '../state/student_report_form_controller.dart';
import '../widgets/report_form_widgets.dart';

/// Halaman "Lapor Kejadian" siswa (S2).
/// Sumber desain: Figma `13 Prototype Student App` -> `S2 L1 - Form Laporan
/// (Langkah 1)`, `S2 L2`, `S2 L3`, `S2 ERR - Validasi Gagal` (360 x 800).
///
/// Formulir 3 langkah:
/// 1. Apa yang terjadi? — jenis kejadian, lokasi/platform, waktu kejadian.
/// 2. Ceritakan singkat. — kronologi (maks. 500 karakter) + bukti opsional.
/// 3. Atur privasi. — ringkasan + pilihan kirim anonim.
///
/// Data dikirim ke server lewat RPC `create_report` sehingga kode tiket
/// dibuat di sisi database. Setelah berhasil, siswa diarahkan ke halaman
/// `S3 - Laporan Terkirim`.
class StudentReportFormPage extends StatefulWidget {
  const StudentReportFormPage({super.key});

  @override
  State<StudentReportFormPage> createState() => _StudentReportFormPageState();
}

class _StudentReportFormPageState extends State<StudentReportFormPage> {
  late final StudentReportFormController _controller;
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _narrativeTextController =
      TextEditingController();
  final TextEditingController _otherLocationTextController =
      TextEditingController();

  /// Byte bukti yang dipilih siswa (belum diunggah).
  Uint8List? _evidenceBytes;
  String _evidenceName = 'bukti.png';
  bool _isSubmittingFlow = false;

  @override
  void initState() {
    super.initState();
    _controller = StudentReportFormController(
      repository: ReportScope.read(context).repository,
    );
    _controller.addListener(_onControllerChanged);
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    _narrativeTextController.dispose();
    _otherLocationTextController.dispose();
    super.dispose();
  }

  void _handleBack() {
    if (_isSubmittingFlow) return;
    if (_controller.step > 1) {
      _controller.back();
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.push(AppRoutes.student);
    }
  }

  Future<void> _pickEvidence() async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 2048,
        maxHeight: 2048,
      );
      if (picked == null) return;
      final Uint8List bytes = await picked.readAsBytes();

      // Validasi sesuai konfigurasi bucket `report-evidence`:
      // maksimal 5 MB, hanya JPEG/PNG/WebP/PDF.
      final String? invalidMessage =
          EvidenceUploader.sizeError(bytes.length) ??
          EvidenceUploader.extensionError(picked.name);
      if (!mounted) return;
      if (invalidMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(invalidMessage),
            backgroundColor: AppColors.danger,
          ),
        );
        return;
      }

      setState(() {
        _evidenceBytes = bytes;
        _evidenceName = picked.name;
      });
      _controller.setHasEvidence(true);
    } catch (_) {
      if (!mounted) return;
      _showError('Gagal membuka galeri. Coba lagi.');
    }
  }

  void _removeEvidence() {
    _evidenceBytes = null;
    _evidenceName = 'bukti.png';
    _controller.setHasEvidence(false);
  }

  void _pickOccurredAt() async {
    final DateTime now = DateTime.now();
    final DateTime? date = await showDatePicker(
      context: context,
      initialDate: _controller.occurredAt,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
      helpText: 'Pilih tanggal kejadian',
      cancelText: 'Batal',
      confirmText: 'OK',
    );
    if (date == null || !mounted) return;

    final TimeOfDay? time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_controller.occurredAt),
      helpText: 'Pilih waktu kejadian',
      cancelText: 'Batal',
      confirmText: 'OK',
    );
    if (!mounted) return;

    final DateTime occurred = DateTime(
      date.year,
      date.month,
      date.day,
      time?.hour ?? _controller.occurredAt.hour,
      time?.minute ?? _controller.occurredAt.minute,
    );
    _controller.setOccurredAt(occurred);
  }

  Future<void> _handleNext() async {
    final bool ok = _controller.next();
    if (!ok) return;
  }

  Future<void> _handleSubmit() async {
    if (_isSubmittingFlow) return;
    setState(() => _isSubmittingFlow = true);
    final Uint8List? evidenceBytes = _evidenceBytes;
    final String evidenceName = _evidenceName;
    try {
      final Report? report = await _controller.submit();
      if (!mounted) return;

      if (report == null) {
        _showError(
          _controller.errorMessage ?? 'Laporan gagal dikirim. Coba lagi.',
        );
        return;
      }

      await _uploadEvidence(report, evidenceBytes, evidenceName);

      if (!mounted) return;
      context.pushReplacement(
        '${AppRoutes.studentReportSent}?kode=${Uri.encodeComponent(report.ticketCode)}',
      );
    } finally {
      if (mounted) setState(() => _isSubmittingFlow = false);
    }
  }

  /// Mengunggah bukti (bila siswa memilihnya) lalu mencatat metadatanya ke
  /// tabel `report_evidence`.
  ///
  /// Bukti bersifat opsional: kegagalan tidak membatalkan laporan yang sudah
  /// terkirim, tetapi kegagalan TIDAK boleh diam-diam — siswa selalu melihat
  /// notifikasi, lalu tetap diarahkan ke S3.
  Future<void> _uploadEvidence(
    Report report,
    Uint8List? bytes,
    String fileName,
  ) async {
    if (bytes == null) return;

    final EvidenceUploadResult result = await EvidenceUploader().upload(
      reportId: report.id,
      bytes: bytes,
      fileName: fileName,
    );
    if (!mounted) return;

    if (!result.isSuccess) {
      _showEvidenceNotice(
        'Bukti gagal diunggah — laporan tetap terkirim tanpa bukti.',
      );
      return;
    }

    // Tanpa `uploaded_by`: kolom itu diisi trigger server dari auth.uid().
    final ReportResult<ReportEvidence> saved = await ReportScope.read(context)
        .repository
        .saveEvidenceMetadata(
          reportId: report.id,
          storagePath: result.objectPath!,
          fileName: fileName,
          mimeType: result.mimeType!,
          fileSizeBytes: result.fileSizeBytes!,
        );
    if (!mounted) return;

    if (!saved.isSuccess) {
      _showEvidenceNotice(
        'Bukti terkirim, tetapi gagal dicatat — guru mungkin tidak '
        'melihat bukti ini.',
      );
    }
  }

  /// Notifikasi non-blocking yang tetap terlihat setelah berpindah ke S3.
  void _showEvidenceNotice(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 4)),
    );
  }

  void _showError(String message) {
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
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Laporan gagal dikirim', style: AppTextStyles.h2),
                const SizedBox(height: AppSpacing.s8),
                Text(
                  message,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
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
          ),
        );
      },
    );
  }

  void _openLocationSheet() {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: AppColors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.card),
        ),
      ),
      builder: (BuildContext sheetContext) {
        return ReportLocationSheet(
          options: kReportLocationOptions,
          selectedOption: _controller.isOtherLocation
              ? kReportLocationOptions.last
              : _controller.location,
          onSelected: (ReportLocation location) {
            Navigator.of(sheetContext).pop();
            _controller.selectLocation(location);
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final int step = _controller.step;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.side,
                AppSpacing.s16,
                AppSpacing.side,
                AppSpacing.s16,
              ),
              child: ReportFormHeader(onBack: _handleBack),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.side,
                  0,
                  AppSpacing.side,
                  AppSpacing.s24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    ReportStepProgress(step: step),
                    const SizedBox(height: AppSpacing.s24),
                    if (step == 1) _buildStepOne(),
                    if (step == 2) _buildStepTwo(),
                    if (step == 3) _buildStepThree(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomBar(step),
    );
  }

  Widget _buildBottomBar(int step) {
    final bool isLast = step == 3;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: Color(0xFFE3E8EE))),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.side,
            AppSpacing.s16,
            AppSpacing.side,
            AppSpacing.s16,
          ),
          child: SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: _controller.isSubmitting || _isSubmittingFlow
                  ? null
                  : (isLast ? _handleSubmit : _handleNext),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                disabledBackgroundColor: const Color(0xFFE4EAE7),
                minimumSize: const Size.fromHeight(48),
                shape: const StadiumBorder(),
              ),
              child: _controller.isSubmitting || _isSubmittingFlow
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.white,
                      ),
                    )
                  : Text(isLast ? 'Kirim Laporan' : 'Lanjut'),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepOne() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text('Apa yang terjadi?', style: AppTextStyles.h1),
        const SizedBox(height: AppSpacing.s24),
        Text('Jenis kejadian', style: AppTextStyles.label),
        const SizedBox(height: AppSpacing.s12),
        Container(
          color: AppColors.background,
          width: double.infinity,
          child: Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: <Widget>[
              for (final ReportIncidentType type in ReportIncidentType.values)
                ReportChoiceChip(
                  label: type.label,
                  isSelected: _controller.incidentType == type,
                  onTap: () => _controller.selectIncidentType(type),
                ),
            ],
          ),
        ),
        if (_controller.invalidField == 'incidentType')
          const ReportValidationError(message: 'Wajib pilih jenis kejadian.'),
        const SizedBox(height: AppSpacing.s24),
        Text('Lokasi atau platform', style: AppTextStyles.label),
        const SizedBox(height: AppSpacing.s12),
        _buildLocationField(),
        if (_controller.isOtherLocation) ...<Widget>[
          const SizedBox(height: AppSpacing.s12),
          TextField(
            controller: _otherLocationTextController,
            maxLength: 100,
            onChanged: _controller.setOtherLocationDetail,
            decoration: const InputDecoration(
              hintText: 'Tulis lokasi atau platform lainnya',
              counterText: '',
            ),
          ),
          if (_controller.invalidField == 'otherLocation')
            const ReportValidationError(
              message: 'Wajib isi lokasi atau platform lainnya.',
            ),
        ],
        if (_controller.invalidField == 'location')
          const ReportValidationError(message: 'Wajib pilih lokasi kejadian.'),
        const SizedBox(height: AppSpacing.s24),
        Text('Tanggal & waktu kejadian', style: AppTextStyles.label),
        const SizedBox(height: AppSpacing.s8),
        _buildDateField(),
      ],
    );
  }

  Widget _buildLocationField() {
    final ReportLocation? location = _controller.location;
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(AppRadius.input),
      child: InkWell(
        onTap: _openLocationSheet,
        borderRadius: BorderRadius.circular(AppRadius.input),
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppRadius.input),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  location?.label ?? 'Pilih lokasi',
                  style: AppTextStyles.body.copyWith(
                    color: location == null ? AppColors.hint : AppColors.text,
                  ),
                ),
              ),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: AppColors.textSecondary,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDateField() {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(AppRadius.input),
      child: InkWell(
        onTap: _pickOccurredAt,
        borderRadius: BorderRadius.circular(AppRadius.input),
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppRadius.input),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  StudentReportFormController.formatOccurredAt(
                    _controller.occurredAt,
                  ),
                  style: AppTextStyles.body,
                ),
              ),
              const Icon(
                Icons.calendar_today_rounded,
                color: AppColors.textSecondary,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepTwo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text('Ceritakan singkat.', style: AppTextStyles.h1),
        const SizedBox(height: AppSpacing.s12),
        Text(
          'Tidak perlu lengkap atau sempurna. Ceritakan bagian yang paling '
          'kamu ingat.',
          style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.s24),
        Text('Kronologi singkat', style: AppTextStyles.label),
        const SizedBox(height: AppSpacing.s12),
        TextField(
          controller: _narrativeTextController,
          maxLength: StudentReportFormController.maxNarrativeLength,
          maxLines: 4,
          onChanged: _controller.setNarrative,
          style: AppTextStyles.body,
          decoration: const InputDecoration(
            hintText: 'Tulis sebisamu, tidak perlu lengkap.',
            counterText: '',
          ),
        ),
        const SizedBox(height: AppSpacing.s8),
        Text(
          'Maksimal ${StudentReportFormController.maxNarrativeLength} karakter',
          style: AppTextStyles.small,
        ),
        if (_controller.invalidField == 'narrative')
          const ReportValidationError(
            message: 'Wajib menulis kronologi kejadian.',
          ),
        const SizedBox(height: AppSpacing.s24),
        Text(
          'Bukti (opsional): foto atau tangkapan layar',
          style: AppTextStyles.label,
        ),
        const SizedBox(height: AppSpacing.s12),
        ReportEvidenceUploader(
          hasEvidence: _controller.hasEvidence,
          onPick: _pickEvidence,
          onRemove: _removeEvidence,
        ),
        const SizedBox(height: AppSpacing.s24),
        const ReportPrivacyNotice(),
      ],
    );
  }

  Widget _buildStepThree() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text('Atur privasi.', style: AppTextStyles.h1),
        const SizedBox(height: AppSpacing.s24),
        ReportSummaryCard(
          anonymous: _controller.isAnonymous,
          onAnonymousChanged: _controller.setAnonymous,
          rows: <({String label, String value})>[
            (label: 'Jenis kejadian', value: _controller.summaryCategoryLabel),
            (label: 'Lokasi', value: _controller.summaryLocationLabel),
            (label: 'Waktu', value: _controller.summaryTimeLabel),
            (label: 'Bukti', value: _controller.summaryEvidenceLabel),
          ],
        ),
      ],
    );
  }
}
