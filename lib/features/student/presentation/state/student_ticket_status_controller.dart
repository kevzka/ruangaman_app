import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../features/reports/domain/entities/report.dart';
import '../../../../features/reports/domain/repositories/report_repository.dart';

/// Status tampilan halaman "Cek Status Tiket" (S4).
enum TicketStatusState {
  /// Belum ada pencarian yang dijalankan.
  idle,

  /// Sedang menghubungi server.
  loading,

  /// Kode tiket ditemukan.
  found,

  /// Kode tiket tidak ditemukan (state S4 NF).
  notFound,

  /// Gagal menghubungi server.
  error,
}

/// Controller halaman "Cek Status Tiket" (S4).
///
/// Sumber desain: Figma `antiBully` -> `13 Prototype Student App`
/// -> frame `S4 NF - Cek Status Tiket (Tidak Ditemukan)` (360 x 800) dan
/// `S4 D - Cek Status Tiket (Ditemukan)` (360 x 800).
///
/// Data diambil dari view bermasking `reports_masked` (RPC
/// `my_report_by_ticket_code`) sehingga identitas asli pelapor tidak pernah
/// masuk ke perangkat.
class StudentTicketStatusController extends ChangeNotifier {
  StudentTicketStatusController(this._repository);

  final ReportRepository _repository;

  TicketStatusState _state = TicketStatusState.idle;
  Report? _report;
  List<ReportMessage> _messages = <ReportMessage>[];
  String? _errorMessage;
  String? _searchedCode;

  /// State tampilan saat ini.
  TicketStatusState get state => _state;

  /// Laporan hasil pencarian (hanya terisi pada state [TicketStatusState.found]).
  Report? get report => _report;

  /// Pesan pada thread, dipakai untuk menyusun timeline riwayat laporan.
  List<ReportMessage> get messages => _messages;

  /// Pesan error untuk state [TicketStatusState.error].
  String? get errorMessage => _errorMessage;

  /// Kode tiket terakhir yang dicari.
  String? get searchedCode => _searchedCode;

  /// True saat server sedang dihubungi.
  bool get isLoading => _state == TicketStatusState.loading;

  /// True bila kode tiket ditemukan.
  bool get isFound => _state == TicketStatusState.found;

  /// True bila kode tiket tidak ditemukan.
  bool get isNotFound => _state == TicketStatusState.notFound;

  /// Memeriksa kode tiket ke server.
  ///
  /// Kode yang tidak ditemukan menghasilkan state [TicketStatusState.notFound]
  /// (bukan error), sesuai frame `S4 NF` pada prototype.
  Future<void> check(String ticketCode) async {
    final String code = ticketCode.trim();
    if (code.isEmpty) {
      _state = TicketStatusState.error;
      _errorMessage = 'Masukkan kode tiket terlebih dahulu.';
      _searchedCode = null;
      _report = null;
      _messages = <ReportMessage>[];
      notifyListeners();
      return;
    }

    _state = TicketStatusState.loading;
    _errorMessage = null;
    notifyListeners();

    final ReportResult<Report> result = await _repository.findByTicketCode(
      code,
    );
    if (!result.isSuccess || result.data == null) {
      _searchedCode = code;
      _report = null;
      _messages = <ReportMessage>[];
      _errorMessage = result.errorMessage;
      _state = result.errorCode == ReportErrorCode.notFound
          ? TicketStatusState.notFound
          : TicketStatusState.error;
      notifyListeners();
      return;
    }

    final Report report = result.data!;
    final ReportResult<List<ReportMessage>> messagesResult = await _repository
        .messages(report.id);

    _searchedCode = code;
    _report = report;
    _messages = messagesResult.isSuccess
        ? messagesResult.data ?? <ReportMessage>[]
        : <ReportMessage>[];
    _state = TicketStatusState.found;
    notifyListeners();
  }

  /// Menghapus hasil pencarian (saat pengguna mengubah kode tiket).
  void reset() {
    if (_state == TicketStatusState.idle) return;
    _state = TicketStatusState.idle;
    _report = null;
    _messages = <ReportMessage>[];
    _errorMessage = null;
    _searchedCode = null;
    notifyListeners();
  }
}

/// Satu titik pada timeline "Riwayat laporan".
class ReportTimelineEntry {
  const ReportTimelineEntry({
    required this.title,
    required this.dateLabel,
    required this.color,
    this.subtitle,
    this.isPending = false,
  });

  /// Judul langkah, mis. "Laporan dikirim".
  final String title;

  /// Label waktu, mis. "12 Nov 2025, 09:15".
  final String dateLabel;

  /// Warna titik timeline.
  final Color color;

  /// Keterangan tambahan, mis. "Menunggu tindak lanjut".
  final String? subtitle;

  /// True bila langkah belum terjadi (ganti warna teks jadi redup).
  final bool isPending;
}
