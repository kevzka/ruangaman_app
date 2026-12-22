import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../features/reports/domain/entities/report.dart';
import '../../../../features/reports/domain/repositories/report_repository.dart';
import '../../../reports/presentation/state/chat_typing_controller.dart';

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
  TeacherChatRoomController(this._repository)
    : _typingController = ChatTypingController(
        _repository,
        ReportSenderRole.guru,
      ) {
    _typingController.addListener(_onTypingChanged);
  }

  final ReportRepository _repository;
  final ChatTypingController _typingController;

  Report? _report;
  List<ReportMessage> _messages = <ReportMessage>[];
  bool _isLoading = true;
  bool _isSending = false;
  String? _errorMessage;
  String? _messagesError;
  bool _isLoadingMessages = false;
  String? _readErrorMessage;
  String? _lastMarkedReadMessageId;

  StreamSubscription<List<ReportMessage>>? _subscription;

  Report? get report => _report;
  List<ReportMessage> get messages => _messages;
  bool get isLoading => _isLoading;
  bool get isSending => _isSending;
  bool get isOtherTyping => _typingController.isOtherTyping;
  String? get errorMessage => _errorMessage;
  String? get typingErrorMessage => _typingController.errorMessage;
  String? get messagesError => _messagesError;
  bool get isLoadingMessages => _isLoadingMessages;
  String? get readErrorMessage => _readErrorMessage;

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
    _typingController.start(_report!.id);
    _errorMessage = null;
    await _loadMessages(_report!.id);

    _isLoading = false;
    notifyListeners();

    _subscribe(_report!.id);
    return true;
  }

  /// Mencoba ulang pemuatan pesan setelah gagal.
  Future<void> retryMessages() async {
    final Report? current = _report;
    if (current == null || _isLoadingMessages) return;

    _isLoadingMessages = true;
    notifyListeners();
    await _loadMessages(current.id);
    notifyListeners();
  }

  Future<void> _loadMessages(String reportId) async {
    _isLoadingMessages = true;
    final ReportResult<List<ReportMessage>> result = await _repository.messages(
      reportId,
    );
    _isLoadingMessages = false;

    if (!result.isSuccess) {
      _messagesError = result.errorMessage ?? 'Gagal memuat pesan percakapan.';
      return;
    }

    _messagesError = null;
    _messages = result.data ?? <ReportMessage>[];
    if (_messages.isNotEmpty) {
      await _markReadThrough(_messages.last.id, notify: false);
    }
  }

  /// Mengirim balasan guru. Laporan otomatis diklaim bila belum ada guru
  /// yang menanganinya.
  Future<bool> reply(String text) async {
    final String content = text.trim();
    if (content.isEmpty) return false;
    if (_report == null) return false;
    _typingController.stopTyping();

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

  /// Menandai pesan yang saat ini dimuat pada ruang chat sebagai sudah dibaca.
  Future<void> markAsRead() async {
    if (_messages.isEmpty) return;
    await _markReadThrough(_messages.last.id);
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
            _messagesError = null;
            _isLoadingMessages = false;
            if (data.isNotEmpty && data.last.id != _lastMarkedReadMessageId) {
              _markReadThrough(data.last.id);
            }
            notifyListeners();
          },
          onError: (Object _) {
            // Kegagalan realtime tidak menghapus data terakhir yang tampil.
          },
        );
  }

  void onComposerChanged(String text) {
    _typingController.onComposerChanged(text);
  }

  void _onTypingChanged() {
    notifyListeners();
  }

  Future<void> _markReadThrough(String messageId, {bool notify = true}) async {
    final Report? current = _report;
    if (current == null || messageId == _lastMarkedReadMessageId) return;

    final ReportResult<void> result = await _repository.markTeacherThreadRead(
      reportId: current.id,
      lastMessageId: messageId,
    );
    if (result.isSuccess) {
      _lastMarkedReadMessageId = messageId;
      _readErrorMessage = null;
    } else {
      _readErrorMessage =
          result.errorMessage ?? 'Gagal menyimpan status baca percakapan.';
    }
    if (notify) notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _typingController.removeListener(_onTypingChanged);
    _typingController.dispose();
    super.dispose();
  }
}
