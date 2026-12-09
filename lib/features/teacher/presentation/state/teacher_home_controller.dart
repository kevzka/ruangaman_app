import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../features/reports/domain/entities/report.dart';
import '../../../../features/reports/domain/repositories/report_repository.dart';

/// Controller Beranda Guru (G2).
///
/// Seluruh angka dan daftar pada halaman ini berasal dari Supabase:
/// - "Perlu ditindaklanjuti" = laporan berstatus `open` yang terlihat guru.
/// - "Pesan belum dibaca" = thread yang sudah diklaim guru ini, dihitung dari
///   pesan siswa yang dikirim setelah balasan terakhir guru.
/// - Statistik = hitungan laporan berdasarkan status dari data yang sama.
///
/// Tidak ada lagi data contoh di memori lokal.
class TeacherHomeController extends ChangeNotifier {
  TeacherHomeController(this._repository);

  final ReportRepository _repository;

  List<Report> _queue = <Report>[];
  List<TeacherThreadSummary> _threads = <TeacherThreadSummary>[];
  List<Report> _allReports = <Report>[];

  bool _isLoading = true;
  String? _errorMessage;

  StreamSubscription<List<Report>>? _reportsSubscription;
  StreamSubscription<List<TeacherThreadSummary>>? _threadsSubscription;

  /// Laporan yang menunggu guru (status `open`).
  List<Report> get queue => _queue;

  /// Thread yang sudah diklaim guru ini.
  List<TeacherThreadSummary> get threads => _threads;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Jumlah laporan baru (antrean terbuka).
  int get newReportCount => _queue.length;

  /// Jumlah laporan yang sedang ditangani (claimed / in_progress).
  int get inProgressCount => _allReports
      .where(
        (Report report) =>
            report.status == ReportStatus.claimed ||
            report.status == ReportStatus.inProgress,
      )
      .length;

  /// Jumlah laporan yang selesai pada bulan berjalan.
  int get resolvedThisMonthCount {
    final DateTime now = DateTime.now();
    return _allReports.where((Report report) {
      if (report.status != ReportStatus.resolved &&
          report.status != ReportStatus.closed) {
        return false;
      }
      final DateTime? at = report.resolvedAt ?? report.updatedAt;
      if (at == null) return false;
      return at.year == now.year && at.month == now.month;
    }).length;
  }

  /// Jumlah thread dengan pesan siswa yang belum dibalas guru.
  int get unreadThreadCount =>
      _threads.where((TeacherThreadSummary thread) => thread.hasUnread).length;

  /// Memuat data lalu mengaktifkan subscription realtime.
  Future<void> start() async {
    _isLoading = true;
    notifyListeners();
    await _refresh();
    _isLoading = false;
    notifyListeners();

    _reportsSubscription ??= _repository.watchReports().listen(
      (List<Report> data) {
        _applyReports(data);
        notifyListeners();
      },
      onError: (Object _) {
        // Kegagalan realtime tidak menghapus data terakhir yang tampil.
      },
    );

    _threadsSubscription ??= _repository.watchTeacherThreads().listen(
      (List<TeacherThreadSummary> data) {
        _threads = _sortThreads(data);
        notifyListeners();
      },
      onError: (Object _) {
        // Kegagalan realtime tidak menghapus data terakhir yang tampil.
      },
    );
  }

  Future<void> refresh() => _refresh();

  Future<void> _refresh() async {
    final ReportResult<List<Report>> reportsResult =
        await _repository.teacherReports();
    if (!reportsResult.isSuccess) {
      _errorMessage = reportsResult.errorMessage;
      notifyListeners();
      return;
    }
    _applyReports(reportsResult.data ?? <Report>[]);

    final ReportResult<List<TeacherThreadSummary>> threadsResult =
        await _repository.teacherThreads();
    if (threadsResult.isSuccess) {
      _threads = _sortThreads(threadsResult.data ?? <TeacherThreadSummary>[]);
    }
    _errorMessage = null;
    notifyListeners();
  }

  /// Urutan tampilan thread: yang punya pesan belum dibalas di atas,
  /// lalu thread terbaru.
  List<TeacherThreadSummary> _sortThreads(
    List<TeacherThreadSummary> threads,
  ) {
    final List<TeacherThreadSummary> sorted = List<TeacherThreadSummary>.from(
      threads,
    );
    sorted.sort((TeacherThreadSummary a, TeacherThreadSummary b) {
      if (a.hasUnread != b.hasUnread) {
        return a.hasUnread ? -1 : 1;
      }
      final DateTime aTime = a.lastMessageAt ?? a.report.createdAt;
      final DateTime bTime = b.lastMessageAt ?? b.report.createdAt;
      return bTime.compareTo(aTime);
    });
    return sorted;
  }

  /// Membagi data laporan menjadi antrean (open) dan daftar lengkap.
  void _applyReports(List<Report> reports) {
    _allReports = reports;
    _queue = reports.where((Report report) => report.isOpen).toList(
      growable: false,
    );
  }

  @override
  void dispose() {
    _reportsSubscription?.cancel();
    _threadsSubscription?.cancel();
    super.dispose();
  }
}
