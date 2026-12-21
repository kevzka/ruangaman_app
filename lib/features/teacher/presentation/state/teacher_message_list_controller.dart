import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../features/reports/domain/entities/report.dart';
import '../../../../features/reports/domain/repositories/report_repository.dart';

enum TeacherMessageFilter {
  semua('Semua'),
  belumDibaca('Belum dibaca'),
  sudahDibaca('Sudah dibaca');

  const TeacherMessageFilter(this.label);

  final String label;
}

/// Controller halaman "Pesan" untuk guru (G5).
///
/// Sumber desain: Figma `antiBully` -> page `14 Prototype Guru BK` ->
/// frame `G5` dan `G5READ` (360 x 800).
///
/// Data berasal dari Supabase:
/// - Daftar percakapan mencakup semua laporan yang memiliki pesan, tanpa
///   membatasi asal laporan, dibaca lewat view bermasking.
/// - Jumlah pesan belum dibaca = pesan siswa setelah batas baca terakhir
///   tersimpan untuk guru pada thread tersebut.
/// - Perubahan data diterima realtime lewat Supabase.
class TeacherMessageListController extends ChangeNotifier {
  TeacherMessageListController(this._repository);

  final ReportRepository _repository;

  List<TeacherThreadSummary> _threads = <TeacherThreadSummary>[];
  bool _isLoading = true;
  String? _errorMessage;
  String _query = '';
  TeacherMessageFilter _filter = TeacherMessageFilter.semua;

  StreamSubscription<List<TeacherThreadSummary>>? _subscription;

  /// Semua percakapan yang memiliki pesan.
  List<TeacherThreadSummary> get threads => _threads;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  TeacherMessageFilter get filter => _filter;

  /// Percakapan setelah pencarian kode tiket dan filter status diterapkan.
  List<TeacherThreadSummary> get visibleThreads {
    return _threads
        .where((TeacherThreadSummary thread) {
          if (_query.isNotEmpty &&
              !thread.ticketCode.toUpperCase().contains(_query)) {
            return false;
          }

          final bool isUnread = _unreadOf(thread) > 0;
          switch (_filter) {
            case TeacherMessageFilter.semua:
              return true;
            case TeacherMessageFilter.belumDibaca:
              return isUnread;
            case TeacherMessageFilter.sudahDibaca:
              return !isUnread;
          }
        })
        .toList(growable: false);
  }

  /// Jumlah percakapan yang punya pesan belum dibaca.
  int get unreadConversationCount => _threads
      .where((TeacherThreadSummary thread) => _unreadOf(thread) > 0)
      .length;

  /// True bila masih ada pesan yang belum dibaca.
  bool get hasUnread => unreadConversationCount > 0;

  /// Memuat daftar percakapan lalu mengaktifkan subscription realtime.
  Future<void> start() async {
    _isLoading = true;
    notifyListeners();
    await _refresh();
    _isLoading = false;
    notifyListeners();

    _subscription ??= _repository.watchTeacherMessageThreads().listen(
      (List<TeacherThreadSummary> data) {
        _threads = _sort(data);
        notifyListeners();
      },
      onError: (Object error) {
        _errorMessage = error.toString();
        notifyListeners();
      },
    );
  }

  Future<void> refresh() => _refresh();

  void setQuery(String value) {
    _query = value.trim().toUpperCase();
    notifyListeners();
  }

  void setFilter(TeacherMessageFilter value) {
    _filter = value;
    notifyListeners();
  }

  Future<void> _refresh() async {
    final ReportResult<List<TeacherThreadSummary>> result = await _repository
        .teacherMessageThreads();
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
    final List<TeacherThreadSummary> sorted = List<TeacherThreadSummary>.from(
      threads,
    );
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
    return thread.unreadCount;
  }

  /// Jumlah pesan belum dibaca untuk sebuah thread (dipakai oleh UI).
  int unreadOf(TeacherThreadSummary thread) => _unreadOf(thread);

  /// Menandai semua pesan yang sudah dimuat pada setiap thread sebagai dibaca.
  Future<void> markAllAsRead() async {
    for (final TeacherThreadSummary thread in _threads) {
      final String? lastMessageId = thread.lastMessageId;
      if (thread.unreadCount == 0 || lastMessageId == null) continue;

      final ReportResult<void> result = await _repository.markTeacherThreadRead(
        reportId: thread.report.id,
        lastMessageId: lastMessageId,
      );
      if (!result.isSuccess) {
        _errorMessage =
            result.errorMessage ?? 'Gagal menandai pesan sudah dibaca.';
        notifyListeners();
        return;
      }
    }
    await _refresh();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
