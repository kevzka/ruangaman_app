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
/// Halaman ini hanya menampilkan percakapan yang berasal dari **Chat
/// Langsung** (`origin = 'chat'`). Ticket Form Laporan tampil di halaman
/// "Laporan Saya".
class StudentChatListController extends ChangeNotifier {
  StudentChatListController(this._repository);

  final ReportRepository _repository;

  List<Report> _reports = <Report>[];
  bool _isLoading = true;
  String? _errorMessage;
  String _query = '';
  StudentChatFilter _filter = StudentChatFilter.semua;
  StreamSubscription<List<Report>>? _subscription;

  /// Id laporan yang sudah dibuka siswa (tanpa pesan belum terbaca).
  final Set<String> _readReportIds = <String>{};

  /// Percakapan Chat Langsung saja.
  List<Report> get allReports => _reports
      .where((Report report) => report.isFromChat)
      .toList(growable: false);

  List<Report> get reports => _reports
      .where((Report report) {
        // if (!report.isFromChat) return false;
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
  String get query => _query;
  StudentChatFilter get filter => _filter;

  /// Jumlah percakapan yang ditampilkan pada header.
  int get conversationCount => _reports.length;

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

  /// Menandai percakapan sebagai sudah dibaca.
  void markAsRead(String reportId) {
    if (_readReportIds.add(reportId)) notifyListeners();
  }

  /// True bila percakapan masih punya balasan guru yang belum dibaca.
  ///
  /// Guru hanya bisa mengambil alih laporan sekaligus membalasnya
  /// (RPC `teacher_reply_and_claim`), sehingga laporan yang sudah ditangani
  /// berarti ada balasan guru yang menunggu dibaca siswa.
  bool isUnread(Report report) {
    if (_readReportIds.contains(report.id)) return false;
    return report.isHandled;
  }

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
