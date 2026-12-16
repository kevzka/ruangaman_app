import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/entities/report.dart';
import '../../domain/repositories/report_repository.dart';

/// Controller daftar laporan milik siswa saat ini.
///
/// Data diambil dari view bermasking `reports_masked` dan diperbarui
/// otomatis lewat Supabase Realtime setiap ada perubahan di tabel
/// `reports`.
class ReportController extends ChangeNotifier {
  ReportController(this._repository);

  final ReportRepository _repository;

  List<Report> _reports = <Report>[];
  bool _isLoading = false;
  String? _errorMessage;
  StreamSubscription<List<Report>>? _subscription;

  List<Report> get reports => _reports;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Memuat daftar laporan sekali dan mengaktifkan subscription realtime.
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
        // Kegagalan realtime tidak mematikan data terakhir yang tampil.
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
