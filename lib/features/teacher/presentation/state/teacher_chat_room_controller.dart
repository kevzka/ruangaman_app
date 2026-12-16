import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../features/reports/domain/entities/report.dart';
import '../../../../features/reports/domain/repositories/report_repository.dart';

/// Controller satu ruang chat guru (G6).
///
/// Sumber data:
/// - Laporan & pesan dibaca lewat view bermasking (`reports_masked`,
///   `report_messages_masked`).
/// - Perubahan data diterima realtime lewat Supabase.
///
/// Aksi guru:
/// - Balasan dikirim lewat RPC `teacher_reply_and_claim` (guru otomatis
///   mengklaim laporan yang ia balas).
/// - Perubahan status memakai RPC `teacher_update_report_status`.
///
/// Bila laporan sudah diklaim guru lain, RPC mengembalikan error
/// "Another teacher already claimed this report" yang ditampilkan ke pengguna
/// tanpa merusak state yang sudah tampil.
class TeacherChatRoomController extends ChangeNotifier {
  TeacherChatRoomController(this._repository);

  final ReportRepository _repository;

  Report? _report;
  List<ReportMessage> _messages = <ReportMessage>[];
  bool _isLoading = true;
  bool _isSending = false;
  String? _errorMessage;

  StreamSubscription<List<ReportMessage>>? _subscription;

  Report? get report => _report;
  List<ReportMessage> get messages => _messages;
  bool get isLoading => _isLoading;
  bool get isSending => _isSending;
  String? get errorMessage => _errorMessage;

  /// True bila guru lain sudah mengklaim laporan ini lebih dulu.
  ///
  /// View bermasking menyembunyikan `assigned_teacher_id` milik guru lain
  /// (menjadi NULL), sehingga deteksi dari data memakai kombinasi
  /// `isClaimed == true && assignedTeacherId == null`. Deteksi dari pesan
  /// error RPC tetap dipertahankan sebagai fallback.
  bool get isClaimedByOtherTeacher {
    final Report? report = _report;
    if (report != null &&
        report.isClaimed &&
        report.assignedTeacherId == null) {
      return true;
    }
    final String? message = _errorMessage;
    if (message == null) return false;
    return message.toLowerCase().contains('already claimed');
  }

  /// Memuat thread berdasarkan kode tiket.
  Future<bool> start({required String ticketCode}) async {
    _isLoading = true;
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
    _errorMessage = null;

    final ReportResult<List<ReportMessage>> messagesResult = await _repository
        .messages(_report!.id);
    if (messagesResult.isSuccess) {
      _messages = messagesResult.data ?? <ReportMessage>[];
    }

    _isLoading = false;
    notifyListeners();

    _subscribe(_report!.id);
    return true;
  }

  /// Mengirim balasan guru. Laporan otomatis diklaim bila belum ada guru
  /// yang menanganinya.
  Future<bool> reply(String text) async {
    final String content = text.trim();
    if (content.isEmpty) return false;
    if (_report == null) return false;

    _isSending = true;
    _errorMessage = null;
    notifyListeners();

    final ReportResult<ReportMessage> result = await _repository.replyAndClaim(
      reportId: _report!.id,
      content: content,
      isAnonymous: false,
    );

    if (!result.isSuccess) {
      _errorMessage = result.errorMessage;
      _isSending = false;
      notifyListeners();
      return false;
    }

    final ReportMessage message = result.data!;
    if (!_messages.any((ReportMessage item) => item.id == message.id)) {
      _messages = <ReportMessage>[..._messages, message];
    }

    // Klaim terisi lewat RPC reply-and-claim; muat ulang laporan agar
    // is_claimed pada tampilan ikut terbarui.
    final ReportResult<Report> refreshed = await _repository.reportById(
      _report!.id,
    );
    if (refreshed.isSuccess) {
      _report = refreshed.data;
    }

    _isSending = false;
    notifyListeners();
    return true;
  }

  /// Mengubah status laporan lewat RPC.
  Future<bool> updateStatus(ReportStatus status) async {
    if (_report == null) return false;

    _errorMessage = null;
    notifyListeners();

    final ReportResult<Report> result = await _repository.updateStatus(
      reportId: _report!.id,
      status: status,
    );
    if (!result.isSuccess) {
      _errorMessage = result.errorMessage;
      notifyListeners();
      return false;
    }
    _report = result.data;
    notifyListeners();
    return true;
  }

  void _subscribe(String reportId) {
    _subscription ??= _repository
        .watchMessages(reportId)
        .listen(
          (List<ReportMessage> data) {
            _messages = data;
            notifyListeners();
          },
          onError: (Object _) {
            // Kegagalan realtime tidak menghapus data terakhir yang tampil.
          },
        );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
