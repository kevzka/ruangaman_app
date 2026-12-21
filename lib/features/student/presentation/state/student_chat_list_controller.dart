import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../features/reports/domain/entities/report.dart';
import '../../../../features/reports/domain/repositories/report_repository.dart';

/// Filter keterbacaan yang tersedia pada daftar percakapan siswa.
enum StudentChatFilter {
  semua('Semua'),
  belumDibaca('Belum dibaca'),
  sudahDibaca('Sudah dibaca');

  const StudentChatFilter(this.label);

  final String label;
}

/// Controller daftar percakapan ("Chat Saya") untuk akun siswa.
///
/// Data diambil dari view bermasking `reports_masked` sehingga identitas
/// asli pelapor tidak pernah masuk ke perangkat, dan diperbarui otomatis
/// lewat Supabase Realtime.
///
/// Setiap laporan pada database mewakili satu percakapan dengan guru.
///
/// Semua laporan siswa ditampilkan di sini, baik dibuat lewat Form Laporan
/// maupun Chat Langsung.
class StudentChatListController extends ChangeNotifier {
  StudentChatListController(this._repository);

  final ReportRepository _repository;

  List<Report> _reports = <Report>[];
  bool _isLoading = true;
  String? _errorMessage;
  String? _unreadErrorMessage;
  String _query = '';
  StudentChatFilter _filter = StudentChatFilter.semua;
  StreamSubscription<List<Report>>? _subscription;
  StreamSubscription<List<String>>? _unreadSubscription;
  Set<String> _unreadReportIds = <String>{};
  bool _isDisposed = false;

  List<Report> get allReports => _reports;

  List<Report> get reports => _reports
      .where((Report report) {
        if (_query.isNotEmpty && !report.ticketCode.contains(_query)) {
          return false;
        }
        switch (_filter) {
          case StudentChatFilter.semua:
            return true;
          case StudentChatFilter.belumDibaca:
            return isUnread(report);
          case StudentChatFilter.sudahDibaca:
            return !isUnread(report);
        }
      })
      .toList(growable: false);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get unreadErrorMessage => _unreadErrorMessage;
  String get query => _query;
  StudentChatFilter get filter => _filter;

  /// Jumlah percakapan yang ditampilkan pada header.
  int get conversationCount => allReports.length;

  /// Mengubah kata kunci pencarian kode tiket.
  void setQuery(String value) {
    _query = value.trim().toUpperCase();
    notifyListeners();
  }

  /// Mengubah filter keterbacaan.
  void setFilter(StudentChatFilter value) {
    _filter = value;
    notifyListeners();
  }

  /// Memuat daftar percakapan sekali lalu mengaktifkan subscription realtime.
  Future<void> start() async {
    _isLoading = true;
    notifyListeners();
    await _refresh();
    await _refreshUnread();
    if (_isDisposed) return;
    _isLoading = false;
    notifyListeners();

    _subscription ??= _repository.watchMyReports().listen(
      (List<Report> data) {
        if (_isDisposed) return;
        _reports = data;
        notifyListeners();
      },
      onError: (Object _) {
        // Kegagalan realtime tidak menghapus data terakhir yang tampil.
      },
    );
    _unreadSubscription ??= _repository.watchStudentUnreadReportIds().listen(
      (List<String> ids) {
        if (_isDisposed) return;
        _unreadReportIds = ids.toSet();
        _unreadErrorMessage = null;
        notifyListeners();
      },
      onError: (Object error) {
        if (_isDisposed) return;
        _unreadErrorMessage = error.toString();
        notifyListeners();
      },
    );
  }

  Future<void> refresh() async {
    await _refresh();
    await _refreshUnread();
  }

  /// True bila percakapan masih punya balasan guru yang belum dibaca.
  bool isUnread(Report report) {
    return _unreadReportIds.contains(report.id);
  }

  Future<void> _refresh() async {
    final ReportResult<List<Report>> result = await _repository.myReports();
    if (_isDisposed) return;
    if (!result.isSuccess) {
      _errorMessage = result.errorMessage;
      notifyListeners();
      return;
    }
    _errorMessage = null;
    _reports = result.data ?? <Report>[];
    notifyListeners();
  }

  Future<void> _refreshUnread() async {
    final ReportResult<List<String>> result = await _repository
        .studentUnreadReportIds();
    if (_isDisposed) return;
    if (!result.isSuccess) {
      _unreadErrorMessage =
          result.errorMessage ?? 'Gagal memuat status baca percakapan.';
      notifyListeners();
      return;
    }
    _unreadErrorMessage = null;
    _unreadReportIds = (result.data ?? <String>[]).toSet();
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _subscription?.cancel();
    _unreadSubscription?.cancel();
    super.dispose();
  }
}
