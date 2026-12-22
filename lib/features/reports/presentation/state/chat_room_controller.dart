import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/entities/report.dart';
import '../../domain/repositories/report_repository.dart';
import 'chat_typing_controller.dart';

/// Controller satu percakapan laporan (ruang chat siswa S6).
///
/// Dua mode:
/// - **Mode lanjutan**: laporan sudah ada, dibuka lewat kode tiket
///   (`findByTicketCode`) atau id laporan.
/// - **Mode chat baru**: siswa baru masuk ke ruang chat tanpa memilih
///   formulir. Laporan baru dibuat di database pada saat pesan pertama
///   dikirim.
///
/// Kebijakan privasi: seluruh laporan siswa dibuat **anonim**
/// (`is_student_anonymous = true`). Ini keputusan produk dan tidak dapat
/// diubah dari UI.
///
/// Sumber data:
/// - Laporan & pesan dibaca lewat view bermasking (`reports_masked`,
///   `report_messages_masked`).
/// - Perubahan data diperbarui otomatis oleh Supabase Realtime.
///
/// Pengiriman memakai **optimistic UI**: pesan langsung tampil di layar dengan
/// ikon loading, lalu ikonnya berubah menjadi *single check* setelah server
/// mengonfirmasi pesan tersimpan. Bila gagal, ikon berubah menjadi tanda
/// gagal dan pesan tetap terlihat agar siswa tidak kehilangan isi cerita.
class ChatRoomController extends ChangeNotifier {
  ChatRoomController(this._repository)
    : _typingController = ChatTypingController(
        _repository,
        ReportSenderRole.siswa,
      ) {
    _typingController.addListener(_onTypingChanged);
  }

  final ReportRepository _repository;
  final ChatTypingController _typingController;

  Report? _report;

  /// Pesan yang sudah dikonfirmasi server (dibaca dari view bermasking).
  List<ReportMessage> _messages = <ReportMessage>[];

  /// Pesan yang sedang dikirim / gagal dikirim (belum ada di server).
  List<ReportMessage> _pendingMessages = <ReportMessage>[];

  bool _isLoading = false;
  bool _isSending = false;
  String? _errorMessage;

  /// True bila ruang chat ini adalah chat baru (laporan belum dibuat).
  bool _isNewChat = false;
  String? _lastReadMessageId;
  String? _readReceiptErrorMessage;
  bool _isDisposed = false;

  /// Semua laporan siswa selalu dibuat anonim.
  static const bool isAnonymous = true;

  /// Kategori default untuk laporan yang dibuat otomatis.
  static const ReportCategory category = ReportCategory.perundungan;

  StreamSubscription<List<ReportMessage>>? _subscription;

  Report? get report => _report;

  /// Daftar pesan gabungan: pesan server + pesan yang masih diproses.
  List<ReportMessage> get messages {
    if (_pendingMessages.isEmpty) return _messages;

    final List<ReportMessage> visiblePending = _pendingMessages
        .where((ReportMessage pending) {
          final bool alreadyInMessages = _messages.any(
            (ReportMessage msg) =>
                msg.id == pending.id ||
                (msg.content == pending.content &&
                    msg.senderRole == pending.senderRole &&
                    msg.createdAt
                            .difference(pending.createdAt)
                            .inSeconds
                            .abs() <=
                        10),
          );
          return !alreadyInMessages;
        })
        .toList(growable: false);

    if (visiblePending.isEmpty) return _messages;

    return <ReportMessage>[..._messages, ...visiblePending];
  }

  bool get isLoading => _isLoading;
  bool get isOtherTyping => _typingController.isOtherTyping;
  String? get typingErrorMessage => _typingController.errorMessage;

  /// True bila masih ada pesan yang belum terkonfirmasi server.
  bool get isSending =>
      _isSending ||
      _pendingMessages.any(
        (ReportMessage item) => item.deliveryStatus.isSending,
      );

  String? get errorMessage => _errorMessage;
  String? get readReceiptErrorMessage => _readReceiptErrorMessage;
  bool get isNewChat => _isNewChat && _report == null;

  /// Kode tiket yang dibuat server setelah laporan pertama dibuat.
  String? get ticketCode => _report?.ticketCode;

  void onComposerChanged(String text) {
    _typingController.onComposerChanged(text);
  }

  /// Memuat percakapan berdasarkan kode tiket yang dipakai siswa.
  ///
  /// [reportId] dipakai bila tersedia (mis. dari navigasi internal),
  /// selain itu repository mencari lewat kode tiket.
  Future<bool> start({
    required String ticketCode,
    String? reportId,
    bool isNewChat = false,
  }) async {
    _isNewChat = isNewChat;
    if (isNewChat) {
      _isLoading = false;
      _errorMessage = null;
      notifyListeners();
      return true;
    }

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
    _typingController.start(_report!.id);
    _errorMessage = null;

    final ReportResult<List<ReportMessage>> messagesResult = await _repository
        .messages(_report!.id);
    if (messagesResult.isSuccess) {
      _messages = messagesResult.data ?? <ReportMessage>[];
      unawaited(_markMessagesRead(_report!.id, _messages));
    }

    _isLoading = false;
    notifyListeners();

    _subscribe(_report!.id);
    return true;
  }

  /// Mengirim pesan siswa ke percakapan.
  ///
  /// Alur:
  /// 1. Pesan langsung ditambahkan ke tampilan dengan status `sending`
  ///    (ikon loading) — tanpa menunggu server.
  /// 2. Pada mode chat baru, laporan dibuat lebih dulu (lewat RPC
  ///    `create_report`) memakai pesan pertama sebagai isi cerita, lalu pesan
  ///    dikirim ke thread yang baru dibuat. Laporan selalu dibuat anonim.
  /// 3. Setelah server mengonfirmasi, ikon berubah menjadi *single check*.
  ///    Bila gagal, ikon berubah menjadi tanda gagal.
  Future<bool> send(String text) async {
    final String content = text.trim();
    if (content.isEmpty) {
      return false;
    }
    _typingController.stopTyping();

    final String localId =
        'local-${DateTime.now().microsecondsSinceEpoch.toString()}';
    final ReportMessage optimistic = ReportMessage(
      id: localId,
      localId: localId,
      reportId: _report?.id ?? '',
      content: content,
      senderRole: ReportSenderRole.siswa,
      senderName: kAnonymousStudentLabelId,
      createdAt: DateTime.now(),
      deliveryStatus: MessageDeliveryStatus.sending,
    );
    _pendingMessages = <ReportMessage>[..._pendingMessages, optimistic];
    _isSending = true;
    _errorMessage = null;
    notifyListeners();

    if (_report == null) {
      final ReportResult<Report> created = await _repository.createReport(
        title: _buildTitle(content),
        description: content,
        category: category,
        isAnonymous: isAnonymous,
        origin: ReportOrigin.chat,
      );
      if (!created.isSuccess) {
        _markFailed(localId);
        _isSending = false;
        _errorMessage = created.errorMessage;
        notifyListeners();
        return false;
      }
      _report = created.data;
      _typingController.start(_report!.id);
      _isNewChat = false;
      _pendingMessages = _pendingMessages
          .map(
            (ReportMessage item) => item.localId == localId
                ? item.copyWith(reportId: _report!.id)
                : item,
          )
          .toList(growable: false);
      _subscribe(_report!.id);
    }

    final ReportResult<ReportMessage> result = await _repository.sendMessage(
      reportId: _report!.id,
      content: content,
    );

    if (!result.isSuccess) {
      _markFailed(localId);
      _isSending = false;
      _errorMessage = result.errorMessage;
      notifyListeners();
      return false;
    }

    final ReportMessage message = result.data!;
    _pendingMessages = _pendingMessages
        .where((ReportMessage item) => item.localId != localId)
        .toList(growable: false);
    if (!_messages.any((ReportMessage item) => item.id == message.id)) {
      _messages = <ReportMessage>[..._messages, message];
    }
    unawaited(_markMessagesRead(_report!.id, _messages));
    _isSending = false;
    _errorMessage = null;
    notifyListeners();
    return true;
  }

  /// Menandai pesan lokal sebagai gagal terkirim (ikon tanda gagal).
  void _markFailed(String localId) {
    _pendingMessages = _pendingMessages
        .map(
          (ReportMessage item) => item.localId == localId
              ? item.copyWith(deliveryStatus: MessageDeliveryStatus.failed)
              : item,
        )
        .toList(growable: false);
  }

  /// Judul laporan otomatis: ringkasan pesan pertama siswa.
  String _buildTitle(String firstMessage) {
    String summary = firstMessage.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (summary.length > 60) {
      summary = '${summary.substring(0, 57)}...';
    }
    return summary.isEmpty ? 'Laporan baru' : summary;
  }

  void _subscribe(String reportId) {
    _subscription ??= _repository
        .watchMessages(reportId)
        .listen(
          (List<ReportMessage> data) {
            _applyRealtime(data);
          },
          onError: (Object _) {
            // Kegagalan realtime tidak mematikan data terakhir yang tampil.
          },
        );
  }

  void _onTypingChanged() {
    if (_isDisposed) return;
    notifyListeners();
  }

  /// Menyinkronkan data realtime dengan daftar pesan lokal.
  ///
  /// Realtime hanya menampilkan pesan dari server, sehingga pesan optimistic
  /// yang sudah terkonfirmasi harus dilepas (ikonnya berubah menjadi single
  /// check) tanpa menggandakan isi pesan.
  void _applyRealtime(List<ReportMessage> data) {
    final List<ReportMessage> incoming = data;
    final List<ReportMessage> stillPending = <ReportMessage>[];

    for (final ReportMessage pending in _pendingMessages) {
      if (pending.deliveryStatus.isSending) {
        final bool alreadyOnServer = incoming.any(
          (ReportMessage item) =>
              item.content == pending.content &&
              item.createdAt.difference(pending.createdAt).inSeconds.abs() <=
                  120,
        );
        if (alreadyOnServer) {
          // Pesan sudah ada di server: cukup tunggu konfirmasi RPC.
          continue;
        }
      }
      stillPending.add(pending);
    }

    _pendingMessages = stillPending;
    _messages = incoming;
    if (_report != null) {
      unawaited(_markMessagesRead(_report!.id, incoming));
    }
    notifyListeners();
  }

  Future<void> _markMessagesRead(
    String reportId,
    List<ReportMessage> messages,
  ) async {
    if (messages.isEmpty) return;
    final ReportMessage latest = messages.last;
    if (latest.id == _lastReadMessageId) return;

    final ReportResult<void> result = await _repository.markStudentThreadRead(
      reportId: reportId,
      lastMessageId: latest.id,
    );
    if (_isDisposed) return;
    if (!result.isSuccess) {
      _readReceiptErrorMessage =
          result.errorMessage ?? 'Gagal menyimpan status baca percakapan.';
      notifyListeners();
      return;
    }

    _lastReadMessageId = latest.id;
    _readReceiptErrorMessage = null;
  }

  @override
  void dispose() {
    _isDisposed = true;
    _subscription?.cancel();
    _typingController.removeListener(_onTypingChanged);
    _typingController.dispose();
    super.dispose();
  }
}
