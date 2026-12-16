import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../features/reports/domain/entities/report.dart';
import '../../../../features/reports/domain/repositories/report_repository.dart';
import 'teacher_read_state.dart';

/// Controller halaman "Pesan" untuk guru (G5).
///
/// Sumber desain: Figma `antiBully` -> page `14 Prototype Guru BK` ->
/// frame `G5` dan `G5READ` (360 x 800).
///
/// Data berasal dari Supabase:
/// - Daftar percakapan = SELURUH ticket Chat Langsung
///   (`origin = 'chat'`), termasuk yang belum diklaim guru, dibaca lewat
///   view bermasking `reports_masked` (+ `report_messages_masked`).
/// - Jumlah pesan belum dibaca = pesan siswa yang dikirim setelah balasan
///   terakhir guru pada thread tersebut.
/// - Perubahan data diterima realtime lewat Supabase.
///
/// Penanda "sudah dibaca" disimpan lokal di [TeacherReadState] karena ini
/// state antarmuka, bukan data bisnis.
class TeacherMessageListController extends ChangeNotifier {
  TeacherMessageListController(this._repository);

  final ReportRepository _repository;

  List<TeacherThreadSummary> _threads = <TeacherThreadSummary>[];
  bool _isLoading = true;
  String? _errorMessage;

  StreamSubscription<List<TeacherThreadSummary>>? _subscription;

  /// Semua percakapan yang ditangani guru.
  List<TeacherThreadSummary> get threads => _threads;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Jumlah percakapan yang punya pesan belum dibaca.
  int get unreadConversationCount =>
      _threads.where((TeacherThreadSummary thread) => _unreadOf(thread) > 0).length;

  /// True bila masih ada pesan yang belum dibaca.
  bool get hasUnread => unreadConversationCount > 0;

  /// Memuat daftar percakapan lalu mengaktifkan subscription realtime.
  Future<void> start() async {
    _isLoading = true;
    notifyListeners();
    await _refresh();
    _isLoading = false;
    notifyListeners();

    _subscription ??= _repository.watchTeacherChatThreads().listen(
      (List<TeacherThreadSummary> data) {
        _threads = _sort(data);
        notifyListeners();
      },
      onError: (Object _) {
        // Kegagalan realtime tidak menghapus data terakhir yang tampil.
      },
    );
  }

  Future<void> refresh() => _refresh();

  Future<void> _refresh() async {
    final ReportResult<List<TeacherThreadSummary>> result =
        await _repository.teacherChatThreads();
    if (!result.isSuccess) {
      _errorMessage = result.errorMessage;
      notifyListeners();
      return;
    }
    _errorMessage = null;
    _threads = _sort(result.data ?? <TeacherThreadSummary>[]);
    notifyListeners();
  }

  /// Urutan tampilan: thread dengan pesan belum dibaca di atas, lalu thread
  /// terbaru.
  List<TeacherThreadSummary> _sort(List<TeacherThreadSummary> threads) {
    final List<TeacherThreadSummary> sorted =
        List<TeacherThreadSummary>.from(threads);
    sorted.sort((TeacherThreadSummary a, TeacherThreadSummary b) {
      final int aUnread = _unreadOf(a);
      final int bUnread = _unreadOf(b);
      if ((aUnread > 0) != (bUnread > 0)) {
        return aUnread > 0 ? -1 : 1;
      }
      final DateTime aTime = a.lastMessageAt ?? a.report.createdAt;
      final DateTime bTime = b.lastMessageAt ?? b.report.createdAt;
      return bTime.compareTo(aTime);
    });
    return sorted;
  }

  /// Jumlah pesan belum dibaca pada sebuah thread.
  ///
  /// Thread yang sudah pernah dibuka guru dianggap sudah dibaca.
  int _unreadOf(TeacherThreadSummary thread) {
    if (TeacherReadState.isRead(thread.report.id)) return 0;
    return thread.unreadCount;
  }

  /// Jumlah pesan belum dibaca untuk sebuah thread (dipakai oleh UI).
  int unreadOf(TeacherThreadSummary thread) => _unreadOf(thread);

  /// Menandai satu percakapan sebagai sudah dibaca.
  void markAsRead(String reportId) {
    if (reportId.isEmpty) return;
    TeacherReadState.markAsRead(reportId);
    notifyListeners();
  }

  /// Menandai seluruh percakapan sebagai sudah dibaca.
  void markAllAsRead() {
    for (final TeacherThreadSummary thread in _threads) {
      TeacherReadState.markAsRead(thread.report.id);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
