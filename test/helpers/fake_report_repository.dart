import 'package:antibully_app/features/reports/domain/entities/report.dart';
import 'package:antibully_app/features/reports/domain/repositories/report_repository.dart';

/// Repository laporan palsu untuk unit test.
class FakeReportRepository implements ReportRepository {
  FakeReportRepository({
    this.reports = const <Report>[],
    this.messageList = const <ReportMessage>[],
    this.createdReport,
    this.failOnFind = false,
    this.sendDelay = Duration.zero,
    this.failOnSend = false,
  });

  final List<Report> reports;
  final List<ReportMessage> messageList;

  /// Laporan yang dikembalikan saat `createReport` dipanggil.
  final Report? createdReport;

  /// Bila true, `findByTicketCode` selalu gagal.
  final bool failOnFind;

  /// Jeda artificial sebelum pesan dianggap terkirim ke server.
  final Duration sendDelay;

  /// Bila true, `sendMessage` selalu gagal.
  final bool failOnSend;

  String? lastTicketCode;
  String? lastMessageContent;

  /// Judul laporan terakhir yang dibuat lewat `createReport`.
  String? createdReportTitle;

  @override
  Future<ReportResult<Report>> createReport({
    required String title,
    String description = '',
    ReportCategory category = ReportCategory.lainnya,
    bool isAnonymous = true,
  }) async {
    createdReportTitle = title;
    if (createdReport == null) {
      return const ReportResult<Report>.failure('Laporan gagal dibuat.');
    }
    return ReportResult<Report>.success(createdReport!);
  }

  @override
  Future<ReportResult<Report>> findByTicketCode(String ticketCode) async {
    lastTicketCode = ticketCode;
    if (failOnFind) {
      return const ReportResult<Report>.failure('Kode tiket tidak ditemukan.');
    }
    for (final Report report in reports) {
      if (report.ticketCode == ticketCode) {
        return ReportResult<Report>.success(report);
      }
    }
    return const ReportResult<Report>.failure('Kode tiket tidak ditemukan.');
  }

  @override
  Future<ReportResult<List<Report>>> myReports() async {
    return ReportResult<List<Report>>.success(reports);
  }

  @override
  Future<ReportResult<List<Report>>> teacherReports() async {
    return ReportResult<List<Report>>.success(reports);
  }

  @override
  Future<ReportResult<Report>> reportById(String reportId) async {
    for (final Report report in reports) {
      if (report.id == reportId) {
        return ReportResult<Report>.success(report);
      }
    }
    return const ReportResult<Report>.failure('Laporan tidak ditemukan.');
  }

  @override
  Future<ReportResult<List<ReportMessage>>> messages(String reportId) async {
    return ReportResult<List<ReportMessage>>.success(messageList);
  }

  @override
  Future<ReportResult<ReportMessage>> sendMessage({
    required String reportId,
    required String content,
  }) async {
    if (sendDelay > Duration.zero) {
      await Future<void>.delayed(sendDelay);
    }
    if (failOnSend) {
      return const ReportResult<ReportMessage>.failure('Pesan gagal dikirim.');
    }
    lastMessageContent = content;
    final ReportMessage message = ReportMessage(
      id: 'm-${content.length}',
      reportId: reportId,
      content: content,
      senderRole: ReportSenderRole.siswa,
      createdAt: DateTime.now(),
      senderName: 'Siswa Anonim',
    );
    return ReportResult<ReportMessage>.success(message);
  }

  @override
  Future<ReportResult<ReportMessage>> replyAndClaim({
    required String reportId,
    required String content,
    required bool isAnonymous,
  }) async {
    return sendMessage(reportId: reportId, content: content);
  }

  @override
  Future<ReportResult<Report>> updateStatus({
    required String reportId,
    required ReportStatus status,
  }) async {
    return reportById(reportId);
  }

  @override
  Stream<List<Report>> watchReports() => const Stream<List<Report>>.empty();

  @override
  Stream<List<ReportMessage>> watchMessages(String reportId) =>
      const Stream<List<ReportMessage>>.empty();
}
