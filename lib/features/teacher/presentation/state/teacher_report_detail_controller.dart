import 'package:flutter/foundation.dart';

import '../../../reports/domain/entities/report.dart';
import '../../../reports/domain/repositories/report_repository.dart';

/// Controller halaman "Detail Laporan" untuk guru (G4).
///
/// Sumber data:
/// - Laporan dibaca dari view bermasking `reports_masked` lewat
///   [ReportRepository.teacherReportByTicketCode], sehingga identitas asli
///   pelapor tidak pernah masuk ke perangkat.
/// - Perubahan status memakai RPC `teacher_update_report_status`.
///
/// Metadata tambahan (lokasi, waktu kejadian, jumlah berkas bukti) disimpan
/// di dalam kolom `description` laporan pada format:
/// ```
/// <kronologi>
/// ---
/// Lokasi: <lokasi>
/// Waktu: <waktu>
/// Bukti: <bukti>
/// ```
/// Controller ini menguraikan metadata tersebut untuk ditampilkan pada
/// kartu "Detail laporan".
///
/// Catatan penting: tabel `reports` **belum** punya kolom catatan internal
/// guru maupun daftar nama berkas bukti, sehingga:
/// - Catatan internal hanya hidup di state lokal halaman (belum tersimpan).
/// - Daftar bukti ditampilkan dari ringkasan "Bukti: ..." pada deskripsi.
class TeacherReportDetailController extends ChangeNotifier {
  TeacherReportDetailController(this._repository);

  final ReportRepository _repository;

  Report? _report;
  bool _isLoading = true;
  bool _isSavingStatus = false;
  String? _errorMessage;

  /// Catatan internal guru (hanya di state lokal, belum tersimpan di DB).
  String _internalNote = '';

  /// Pesan singkat yang muncul setelah status berhasil diubah.
  String? _statusNotice;

  /// Ringkasan lokasi kejadian dari metadata deskripsi.
  String _location = '';

  /// Ringkasan waktu kejadian dari metadata deskripsi.
  String _occurredAtLabel = '';

  /// Ringkasan bukti: mis. "Dilampirkan" atau "Tidak dilampirkan".
  String _evidenceLabel = '';

  /// Nama berkas bukti bila tersimpan (saat ini baru dari metadata).
  List<String> _evidenceFiles = <String>[];

  Report? get report => _report;
  bool get isLoading => _isLoading;
  bool get isSavingStatus => _isSavingStatus;
  String? get errorMessage => _errorMessage;
  String get internalNote => _internalNote;
  String? get statusNotice => _statusNotice;
  String get locationLabel => _location;
  String get occurredAtLabel => _occurredAtLabel;
  String get evidenceLabel => _evidenceLabel;
  List<String> get evidenceFiles => _evidenceFiles;

  /// Status aktif yang dipilih pada bottom sheet "Ubah status".
  ReportStatus _pendingStatus = ReportStatus.open;

  ReportStatus get pendingStatus => _pendingStatus;

  /// Memuat laporan berdasarkan kode tiket.
  Future<bool> start({required String ticketCode}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final ReportResult<Report> result = await _repository
        .teacherReportByTicketCode(ticketCode);
    if (!result.isSuccess) {
      _errorMessage = result.errorMessage;
      _isLoading = false;
      notifyListeners();
      return false;
    }

    _report = result.data;
    _pendingStatus = _report!.status;
    _parseMetadata(_report!.description);
    _isLoading = false;
    notifyListeners();
    return true;
  }

  /// Memilih status baru pada bottom sheet.
  void selectPendingStatus(ReportStatus status) {
    _pendingStatus = status;
    notifyListeners();
  }

  /// Mengubah status laporan lewat RPC.
  ///
  /// Mengembalikan `true` bila berhasil. Bila laporan sudah diklaim guru
  /// lain, error ditampilkan tanpa merusak state yang sudah tampil.
  Future<bool> saveStatus() async {
    final Report? current = _report;
    if (current == null || _isSavingStatus) return false;

    _isSavingStatus = true;
    _errorMessage = null;
    notifyListeners();

    final ReportResult<Report> result = await _repository.updateStatus(
      reportId: current.id,
      status: _pendingStatus,
    );

    _isSavingStatus = false;

    if (!result.isSuccess) {
      _errorMessage = result.errorMessage;
      notifyListeners();
      return false;
    }

    _report = result.data;
    _statusNotice =
        'Status laporan diubah menjadi ${_report!.status.label}.';
    notifyListeners();
    return true;
  }

  /// Mengubah isi catatan internal (state lokal).
  void setInternalNote(String value) {
    _internalNote = value;
    notifyListeners();
  }

  /// Menghapus pesan notifikasi status.
  void clearStatusNotice() {
    _statusNotice = null;
    notifyListeners();
  }

  /// Menguraikan metadata yang disimpan setelah pemisah `---` pada deskripsi.
  void _parseMetadata(String description) {
    _location = '';
    _occurredAtLabel = '';
    _evidenceLabel = '';
    _evidenceFiles = <String>[];

    final int separator = description.indexOf('---');
    if (separator < 0) return;

    final String metadata = description.substring(separator + 3);
    for (final String rawLine in metadata.split('\n')) {
      final String line = rawLine.trim();
      if (line.isEmpty) continue;
      final int colon = line.indexOf(':');
      if (colon < 0) continue;
      final String key = line.substring(0, colon).trim().toLowerCase();
      final String value = line.substring(colon + 1).trim();
      if (value.isEmpty) continue;

      switch (key) {
        case 'lokasi':
          _location = value;
        case 'waktu':
          _occurredAtLabel = value;
        case 'bukti':
          _evidenceLabel = value;
          if (value.toLowerCase() != 'dilampirkan' &&
              value.toLowerCase() != 'tidak dilampirkan') {
            _evidenceFiles = <String>[value];
          }
      }
    }
  }
}
