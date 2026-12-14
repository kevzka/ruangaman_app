import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../features/reports/domain/entities/report.dart';
import '../../../../features/reports/domain/repositories/report_repository.dart';

/// Controller halaman "Laporan Saya" untuk akun siswa.
///
/// Data diambil dari view bermasking `reports_masked` (identitas asli
/// pelapor tidak pernah masuk ke perangkat) dan diperbarui otomatis lewat
/// Supabase Realtime channel `reports-live`.
class StudentReportListController extends ChangeNotifier {
  StudentReportListController(this._repository);

  final ReportRepository _repository;

  List<Report> _reports = <Report>[];
  bool _isLoading = true;
  String? _errorMessage;
  StreamSubscription<List<Report>>? _subscription;

  List<Report> get reports => _reports;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Jumlah laporan yang tampil pada subtitle header.
  int get reportCount => _reports.length;

  /// Memuat daftar laporan sekali lalu mengaktifkan subscription realtime.
  Future<void> start() async {
    _isLoading = true;
    notifyListeners();
    await _refresh();
    _isLoading = false;
    notifyListeners();

    _subscription ??= _repository.watchReports().listen(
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
