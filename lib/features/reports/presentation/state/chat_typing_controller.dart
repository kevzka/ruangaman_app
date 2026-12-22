import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/entities/report.dart';
import '../../domain/repositories/report_repository.dart';

class ChatTypingController extends ChangeNotifier {
  ChatTypingController(this._repository, this._senderRole);

  final ReportRepository _repository;
  final ReportSenderRole _senderRole;

  ChatTypingSession? _session;
  StreamSubscription<bool>? _subscription;
  Timer? _typingStopTimer;
  Timer? _typingHeartbeatTimer;
  Timer? _otherTypingTimer;
  bool _isTyping = false;
  bool _isOtherTyping = false;
  bool _isDisposed = false;
  String? _errorMessage;

  bool get isOtherTyping => _isOtherTyping;
  String? get errorMessage => _errorMessage;

  void start(String reportId) {
    if (_session != null) return;

    final ChatTypingSession session = _repository.openTypingSession(
      reportId: reportId,
      senderRole: _senderRole,
    );
    _session = session;
    _subscription = session.otherIsTyping.listen(
      _onOtherTypingChanged,
      onError: (Object _) => _setError(),
    );
  }

  void onComposerChanged(String text) {
    if (text.trim().isEmpty) {
      stopTyping();
      return;
    }

    _typingStopTimer?.cancel();
    if (!_isTyping) {
      _isTyping = true;
      _broadcast(true);
      _typingHeartbeatTimer = Timer.periodic(
        const Duration(seconds: 2),
        (_) => _broadcast(true),
      );
    }
    _typingStopTimer = Timer(const Duration(seconds: 3), stopTyping);
  }

  void stopTyping() {
    _typingStopTimer?.cancel();
    _typingStopTimer = null;
    _typingHeartbeatTimer?.cancel();
    _typingHeartbeatTimer = null;
    if (!_isTyping) return;

    _isTyping = false;
    _broadcast(false);
  }

  void _onOtherTypingChanged(bool isTyping) {
    _otherTypingTimer?.cancel();
    if (_isOtherTyping != isTyping) {
      _isOtherTyping = isTyping;
      notifyListeners();
    }
    if (isTyping) {
      _otherTypingTimer = Timer(const Duration(seconds: 5), () {
        if (_isDisposed || !_isOtherTyping) return;
        _isOtherTyping = false;
        notifyListeners();
      });
    }
  }

  void _broadcast(bool isTyping) {
    final ChatTypingSession? session = _session;
    if (session == null) return;

    unawaited(
      session.setTyping(isTyping).then<void>((_) {
        if (_isDisposed || _errorMessage == null) return;
        _errorMessage = null;
        notifyListeners();
      }, onError: (Object _) => _setError()),
    );
  }

  void _setError() {
    if (_isDisposed || _errorMessage != null) return;
    _errorMessage = 'Indikator mengetik tidak tersedia.';
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _typingStopTimer?.cancel();
    _typingHeartbeatTimer?.cancel();
    _otherTypingTimer?.cancel();
    _subscription?.cancel();
    final ChatTypingSession? session = _session;
    if (session != null) {
      unawaited(
        session.close().catchError((Object error, StackTrace stackTrace) {
          debugPrint('Gagal menutup kanal indikator mengetik: $error');
        }),
      );
    }
    super.dispose();
  }
}
