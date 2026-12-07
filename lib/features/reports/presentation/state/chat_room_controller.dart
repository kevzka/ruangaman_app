import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/entities/report.dart';
import '../../domain/repositories/report_repository.dart';

/// Controller satu percakapan laporan (ruang chat siswa S6).
///
/// Sumber data:
/// - Laporan & pesan dibaca lewat view bermasking (`reports_masked`,
///   `report_messages_masked`).
/// - Perubahan data diperbarui otomatis oleh Supabase Realtime.
class ChatRoomController extends ChangeNotifier {
  ChatRoomController(this._repository);

  final ReportRepository _repository;

  Report? _report;
  List<ReportMessage> _messages = <ReportMessage>[];
  bool _isLoading = false;
  bool _isSending = false;
  String? _errorMessage;

  StreamSubscription<List<ReportMessage>>? _subscription;

  Report? get report => _report;
  List<ReportMessage> get messages => _messages;
  bool get isLoading => _isLoading;
  bool get isSending => _isSending;
  String? get errorMessage => _errorMessage;

  /// Memuat percakapan berdasarkan kode tiket yang dipakai siswa.
  ///
  /// [reportId] dipakai bila tersedia (mis. dari navigasi internal),
  /// selain itu repository mencari lewat kode tiket.
  Future<bool> start({
    required String ticketCode,
    String? reportId,
  }) async {
    _isLoading = true;
    notifyListeners();

    final ReportResult<Report> reportResult;
    if (reportId != null && reportId.isNotEmpty) {
      reportResult = await _repository.reportById(reportId);
    } else {
      reportResult = await _repository.findByTicketCode(ticketCode);
    }

    if (!reportResult.isSuccess) {
      _errorMessage = reportResult.errorMessage;
      _isLoading = false;
      notifyListeners();
      return false;
    }

    _report = reportResult.data;
    _errorMessage = null;

    final ReportResult<List<ReportMessage>> messagesResult = await _repository
        .messages(_report!.id);
    if (messagesResult.isSuccess) {
      _messages = messagesResult.data ?? <ReportMessage>[];
    }

    _isLoading = false;
    notifyListeners();

    _subscription ??= _repository.watchMessages(_report!.id).listen(
      (List<ReportMessage> data) {
        _messages = data;
        notifyListeners();
      },
      onError: (Object _) {
        // Kegagalan realtime tidak mematikan data terakhir yang tampil.
      },
    );
    return true;
  }

  /// Mengirim pesan siswa ke percakapan.
  Future<bool> send(String text) async {
    final String content = text.trim();
    if (content.isEmpty || _report == null || _isSending) {
      return false;
    }
    _isSending = true;
    notifyListeners();

    final ReportResult<ReportMessage> result = await _repository.sendMessage(
      reportId: _report!.id,
      content: content,
    );

    _isSending = false;
    if (!result.isSuccess) {
      _errorMessage = result.errorMessage;
      notifyListeners();
      return false;
    }

    _errorMessage = null;
    final ReportMessage message = result.data!;
    if (!_messages.any((ReportMessage item) => item.id == message.id)) {
      _messages = <ReportMessage>[..._messages, message];
    }
    notifyListeners();
    return true;
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
