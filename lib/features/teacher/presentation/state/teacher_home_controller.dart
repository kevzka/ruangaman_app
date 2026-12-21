import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../features/reports/domain/entities/report.dart';
import '../../../../features/reports/domain/repositories/report_repository.dart';

/// Controller Beranda Guru (G2).
///
/// Seluruh angka dan daftar pada halaman ini berasal dari Supabase:
/// - "Perlu ditindaklanjuti" = laporan berstatus `open` yang terlihat guru.
/// - "Pesan belum dibaca" = pesan siswa setelah batas baca terakhir guru
///   pada thread yang sudah diklaim guru ini.
/// - Statistik = hitungan laporan berdasarkan status dari data yang sama.
///
/// Tidak ada lagi data contoh di memori lokal.
class TeacherHomeController extends ChangeNotifier {
  TeacherHomeController(this._repository);

  final ReportRepository _repository;

  List<Report> _queue = <Report>[];
  List<TeacherThreadSummary> _threads = <TeacherThreadSummary>[];
  List<TeacherThreadSummary> _chatThreads = <TeacherThreadSummary>[];
  List<Report> _allReports = <Report>[];

  /// Ticket Chat Langsung yang terlihat guru (antrean + yang diklaim).
  List<Report> _chatReports = <Report>[];

  bool _isLoading = true;
  String? _errorMessage;

  StreamSubscription<List<Report>>? _reportsSubscription;
  StreamSubscription<List<Report>>? _chatReportsSubscription;
  StreamSubscription<List<TeacherThreadSummary>>? _threadsSubscription;
  StreamSubscription<List<TeacherThreadSummary>>? _chatThreadsSubscription;

  /// Laporan Form yang masih menunggu guru: status `open` dan belum
  /// diklaim siapa pun.
  List<Report> get queue => _queue;

  /// Thread yang sudah diklaim guru ini.
  List<TeacherThreadSummary> get threads => _threads;

  /// Thread yang memiliki pesan siswa yang belum dibaca.
  List<TeacherThreadSummary> get unreadThreads => _threads
      .where((TeacherThreadSummary thread) => thread.hasUnread)
      .toList(growable: false);

  /// Ticket Chat Langsung yang menunggu guru (belum ada guru yang klaim).
  List<TeacherThreadSummary> get chatQueue => _chatThreads
      .where((TeacherThreadSummary thread) => thread.report.isOpen)
      .toList(growable: false);

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Jumlah laporan baru dari Form Laporan (antrean terbuka).
  int get newReportCount => _queue.length;

  /// Jumlah percakapan Chat Langsung yang belum diklaim guru.
  int get newChatCount => chatQueue.length;

  /// Jumlah laporan yang sedang ditangani (sudah diklaim / in_progress).
  ///
  /// Menghitung ticket Form Laporan dan Chat Langsung sekaligus. Dengan
  /// model baru, tiket yang diklaim tetap berstatus `open`, sehingga
  /// "sedang diproses" ditentukan dari `isClaimed`, bukan status.
  int get inProgressCount => _allVisibleReports
      .where(
        (Report report) =>
            report.isClaimed || report.status == ReportStatus.inProgress,
      )
      .length;

  /// Jumlah laporan yang selesai pada bulan berjalan.
  int get resolvedThisMonthCount {
    final DateTime now = DateTime.now();
    return _allVisibleReports.where((Report report) {
      if (report.status != ReportStatus.resolved) {
        return false;
      }
      final DateTime? at = report.resolvedAt ?? report.updatedAt;
      if (at == null) return false;
      return at.year == now.year && at.month == now.month;
    }).length;
  }

  /// Jumlah thread yang memiliki pesan siswa yang belum dibaca guru.
  int get unreadThreadCount => unreadThreads.length;

  /// Seluruh ticket yang terlihat guru (Form Laporan + Chat Langsung).
  List<Report> get _allVisibleReports => <Report>[
        ..._allReports,
        ..._chatReports.where(
          (Report chat) =>
              !_allReports.any((Report report) => report.id == chat.id),
        ),
      ];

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

    _chatReportsSubscription ??= _repository.watchTeacherChatReports().listen(
      (List<Report> data) {
        _chatReports = data;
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
      onError: (Object error) {
        _errorMessage = error.toString();
        notifyListeners();
      },
    );

    _chatThreadsSubscription ??= _repository.watchTeacherChatThreads().listen(
      (List<TeacherThreadSummary> data) {
        _chatThreads = data;
        notifyListeners();
      },
      onError: (Object error) {
        _errorMessage = error.toString();
        notifyListeners();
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

    String? refreshError;
    final ReportResult<List<TeacherThreadSummary>> threadsResult =
        await _repository.teacherThreads();
    if (threadsResult.isSuccess) {
      _threads = _sortThreads(threadsResult.data ?? <TeacherThreadSummary>[]);
    } else {
      refreshError = threadsResult.errorMessage;
    }

    final ReportResult<List<TeacherThreadSummary>> chatThreadsResult =
        await _repository.teacherChatThreads();
    if (chatThreadsResult.isSuccess) {
      _chatThreads = chatThreadsResult.data ?? <TeacherThreadSummary>[];
    } else {
      refreshError ??= chatThreadsResult.errorMessage;
    }

    final ReportResult<List<Report>> chatReportsResult =
        await _repository.teacherChatReports();
    if (chatReportsResult.isSuccess) {
      _chatReports = chatReportsResult.data ?? <Report>[];
    } else {
      refreshError ??= chatReportsResult.errorMessage;
    }
    _errorMessage = refreshError;
    notifyListeners();
  }

  /// Urutan tampilan thread: yang punya pesan belum dibaca di atas,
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
    _chatReportsSubscription?.cancel();
    _threadsSubscription?.cancel();
    _chatThreadsSubscription?.cancel();
    super.dispose();
  }
}
