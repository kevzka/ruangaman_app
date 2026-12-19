import 'package:flutter/foundation.dart';

import '../../../reports/domain/entities/report.dart';
import '../../../reports/domain/entities/report_evidence.dart';
import '../../../reports/domain/repositories/report_repository.dart';

/// Controller halaman "Detail Laporan" untuk guru (G4).
///
/// Sumber data:
/// - Laporan dibaca dari view bermasking `reports_masked` lewat
///   [ReportRepository.teacherReportByTicketCode], sehingga identitas asli
///   pelapor tidak pernah masuk ke perangkat.
/// - Daftar bukti dibaca dari tabel `report_evidence` (kolom ber-grant,
///   tanpa identitas pengunggah); isi berkas diunduh lewat signed URL dari
///   bucket privat `report-evidence`.
/// - Perubahan status memakai RPC `teacher_update_report_status`.
///
/// Metadata tambahan (lokasi, waktu kejadian) tetap diuraikan dari kolom
/// `description` laporan pada format:
/// ```
/// <kronologi>
/// ---
/// Lokasi: <lokasi>
/// Waktu: <waktu>
/// Bukti: <bukti>
/// ```
///
/// Catatan penting soal bukti: RLS membuat berkas bukti hanya terlihat
/// oleh guru yang ditugaskan. Bila laporan belum diklaim siapa pun, query
/// `evidences` SUKSES tetapi mengembalikan 0 baris — itu bukan error.
/// Karena itu controller membedakan [evidenceError] (query gagal, bisa
/// dicoba ulang lewat [retryEvidence]) dari daftar kosong (sukses tapi
/// tidak ada baris yang terlihat), dan memuat ulang bukti setelah status
/// berubah karena klaim otomatis membuka akses baca bukti.
///
/// Label "Bukti: Dilampirkan" dari deskripsi hanya dipakai sebagai
/// fallback untuk laporan lama yang berkasnya belum tercatat di
/// `report_evidence`.
class TeacherReportDetailController extends ChangeNotifier {
  TeacherReportDetailController(this._repository);

  final ReportRepository _repository;

  Report? _report;
  bool _isLoading = true;
  bool _isSavingStatus = false;
  String? _errorMessage;

  /// Error terakhir saat memuat daftar bukti (null = query sukses).
  String? _evidenceError;

  /// Catatan internal guru (hanya di state lokal, belum tersimpan di DB).
  String _internalNote = '';

  /// Pesan singkat yang muncul setelah status berhasil diubah.
  String? _statusNotice;

  /// Ringkasan lokasi kejadian dari metadata deskripsi.
  String _location = '';

  /// Ringkasan waktu kejadian dari metadata deskripsi.
  String _occurredAtLabel = '';

  /// Ringkasan bukti dari metadata deskripsi (fallback laporan lama).
  String _evidenceLabel = '';

  /// Berkas bukti nyata dari tabel `report_evidence`.
  List<ReportEvidence> _evidences = <ReportEvidence>[];

  Report? get report => _report;
  bool get isLoading => _isLoading;
  bool get isSavingStatus => _isSavingStatus;
  String? get errorMessage => _errorMessage;
  String get internalNote => _internalNote;
  String? get statusNotice => _statusNotice;
  String get locationLabel => _location;
  String get occurredAtLabel => _occurredAtLabel;
  String get evidenceLabel => _evidenceLabel;

  /// Daftar berkas bukti yang bisa diunduh guru.
  List<ReportEvidence> get evidences => _evidences;

  /// Pesan error terakhir saat memuat daftar bukti, atau null bila query
  /// sukses (termasuk sukses dengan daftar kosong karena RLS menyaring
  /// baris untuk guru yang belum ditugaskan).
  String? get evidenceError => _evidenceError;

  /// True bila laporan ditugaskan ke guru yang sedang login.
  ///
  /// View bermasking hanya mengekspos `assigned_teacher_id` milik viewer
  /// sendiri: bila nilainya terisi, guru itu adalah kita. Guru lain yang
  /// membaca tiket yang sudah diklaim melihat nilai ini sebagai null.
  bool get isAssignedToMe => _report?.assignedTeacherId != null;

  /// Status aktif yang dipilih pada bottom sheet "Ubah status".
  ReportStatus _pendingStatus = ReportStatus.open;

  ReportStatus get pendingStatus => _pendingStatus;

  /// Memuat laporan beserta daftar buktinya berdasarkan kode tiket.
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
    _evidences = <ReportEvidence>[];
    _evidenceError = null;

    // Kegagalan memuat bukti tidak fatal, tetapi TIDAK ditelan diam-diam:
    // UI membedakan "gagal memuat" dari "sukses tapi tidak ada berkas yang
    // terlihat" (RLS menyaring baris untuk guru yang belum ditugaskan).
    await _loadEvidences();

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
    // Mengubah status dari `open` otomatis mengklaim laporan, dan klaim
    // membuka akses baca bukti (RLS). Muat ulang daftarnya tanpa menunggu
    // pengguna membuka ulang halaman.
    await _loadEvidences();
    notifyListeners();
    return true;
  }

  /// Memuat (atau memuat ulang) daftar bukti dari `report_evidence`.
  Future<void> _loadEvidences() async {
    final Report? report = _report;
    if (report == null) return;

    try {
      final ReportResult<List<ReportEvidence>> evidenceResult =
          await _repository.evidences(report.id);
      if (!evidenceResult.isSuccess) {
        _evidenceError =
            evidenceResult.errorMessage ?? 'Gagal memuat daftar bukti.';
        _evidences = <ReportEvidence>[];
        return;
      }
      _evidenceError = null;
      _evidences = evidenceResult.data ?? <ReportEvidence>[];
    } catch (_) {
      // Repository di luar kontrak melempar exception: catat sebagai
      // kegagalan agar bisa dicoba ulang, bukan sebagai daftar kosong.
      _evidenceError = 'Gagal memuat daftar bukti.';
      _evidences = <ReportEvidence>[];
    }
  }

  /// Mencoba memuat ulang daftar bukti, mis. setelah gagal atau setelah
  /// laporan baru saja diklaim sehingga akses baca bukti terbuka.
  Future<void> retryEvidence() async {
    if (_report == null) return;
    await _loadEvidences();
    notifyListeners();
  }

  /// Menyiapkan signed URL unduhan sementara untuk satu berkas bukti.
  ///
  /// Bucket `report-evidence` privat, jadi unduhan tidak memakai
  /// `getPublicUrl`.
  Future<ReportResult<String>> downloadUrl(ReportEvidence evidence) {
    return _repository.evidenceDownloadUrl(evidence.storagePath);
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
      }
    }
  }
}
