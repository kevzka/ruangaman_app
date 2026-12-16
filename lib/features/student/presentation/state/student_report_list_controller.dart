import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../features/reports/domain/entities/report.dart';
import '../../../../features/reports/domain/repositories/report_repository.dart';

/// Filter status yang tersedia pada daftar laporan siswa.
enum StudentReportFilter {
  semua('Semua'),
  baru('Baru'),
  diproses('Diproses'),
  selesai('Selesai');

  const StudentReportFilter(this.label);

  final String label;

  /// True bila laporan masuk dalam filter ini.
  ///
  /// Dengan model baru (`is_claimed` terpisah dari `status`), tiket yang
  /// sudah diklaim guru tetap berstatus `open`. Karena itu:
  /// - Baru     = status `open` dan belum diklaim guru mana pun.
  /// - Diproses = sudah diklaim (atau in_progress) dan belum selesai.
  /// - Selesai  = status `resolved`.
  bool matches(Report report) {
    switch (this) {
      case StudentReportFilter.semua:
        return true;
      case StudentReportFilter.baru:
        return report.status == ReportStatus.open && !report.isClaimed;
      case StudentReportFilter.diproses:
        return report.isInProgress ||
            report.status == ReportStatus.inProgress;
      case StudentReportFilter.selesai:
        return report.status == ReportStatus.resolved;
    }
  }
}

/// Controller halaman "Laporan Saya" untuk akun siswa.
///
/// Data diambil dari view bermasking `reports_masked` (identitas asli
/// pelapor tidak pernah masuk ke perangkat) dan diperbarui otomatis lewat
/// Supabase Realtime channel `reports-live`.
///
/// Halaman ini hanya menampilkan tiket yang dibuat lewat **Form Laporan**
/// (`origin = 'form'`). Ticket dari jalur Chat Langsung tampil di halaman
/// "Chat Saya".
class StudentReportListController extends ChangeNotifier {
  StudentReportListController(this._repository);

  final ReportRepository _repository;

  List<Report> _reports = <Report>[];
  bool _isLoading = true;
  String? _errorMessage;
  String _query = '';
  StudentReportFilter _filter = StudentReportFilter.semua;
  StreamSubscription<List<Report>>? _subscription;

  /// Laporan yang dibuat lewat Form Laporan saja.
  List<Report> get formReports => _reports
      .where((Report report) => report.isFromForm)
      .toList(growable: false);

  List<Report> get reports => _reports
      .where((Report report) {
        if (!report.isFromForm) return false;
        if (!_filter.matches(report)) return false;
        return _query.isEmpty || report.ticketCode.contains(_query);
      })
      .toList(growable: false);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get query => _query;
  StudentReportFilter get filter => _filter;

  /// Jumlah laporan yang tampil pada subtitle header.
  int get reportCount => formReports.length;

  /// Mengubah kata kunci pencarian kode tiket.
  void setQuery(String value) {
    _query = value.trim().toUpperCase();
    notifyListeners();
  }

  /// Mengubah filter status.
  void setFilter(StudentReportFilter value) {
    _filter = value;
    notifyListeners();
  }

  /// Memuat daftar laporan sekali lalu mengaktifkan subscription realtime.
  Future<void> start() async {
    _isLoading = true;
    notifyListeners();
    await _refresh();
    _isLoading = false;
    notifyListeners();

    _subscription ??= _repository.watchMyReports().listen(
      (List<Report> data) {
        _reports = data;
        notifyListeners();
      },
      onError: (Object _) {
        // Kegagalan realtime tidak menghapus data terakhir yang tampil.
      },
    );
  }

  Future<void> refresh() => _refresh();

  Future<void> _refresh() async {
    final ReportResult<List<Report>> result = await _repository.myReports();
    if (!result.isSuccess) {
      _errorMessage = result.errorMessage;
      notifyListeners();
      return;
    }
    _errorMessage = null;
    _reports = result.data ?? <Report>[];
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
