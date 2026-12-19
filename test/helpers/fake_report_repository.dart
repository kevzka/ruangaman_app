import 'package:antibully_app/features/reports/domain/entities/report.dart';
import 'package:antibully_app/features/reports/domain/entities/report_evidence.dart';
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
    this.myReportsUpdates = const Stream<List<Report>>.empty(),
    this.evidenceList = const <ReportEvidence>[],
    this.failOnSaveEvidence = false,
  });

  final List<Report> reports;
  final List<ReportMessage> messageList;
  final Stream<List<Report>> myReportsUpdates;

  /// Daftar bukti yang dikembalikan `evidences`.
  List<ReportEvidence> evidenceList;

  /// Bila true, `saveEvidenceMetadata` selalu gagal.
  final bool failOnSaveEvidence;

  /// Metadata bukti terakhir yang disimpan.
  ReportEvidence? lastSavedEvidence;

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

  /// Asal tiket terakhir yang dibuat lewat `createReport`.
  ReportOrigin? createdReportOrigin;

  @override
  Future<ReportResult<Report>> createReport({
    required String title,
    String description = '',
    ReportCategory category = ReportCategory.lainnya,
    bool isAnonymous = true,
    ReportOrigin origin = ReportOrigin.form,
  }) async {
    createdReportTitle = title;
    createdReportOrigin = origin;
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
    return ReportResult<List<Report>>.success(
      reports.where((Report r) => r.isFromForm).toList(growable: false),
    );
  }

  @override
  Future<ReportResult<List<Report>>> teacherChatReports() async {
    return ReportResult<List<Report>>.success(
      reports.where((Report r) => r.isFromChat).toList(growable: false),
    );
  }

  @override
  Future<ReportResult<Report>> teacherReportByTicketCode(
    String ticketCode,
  ) async {
    for (final Report report in reports) {
      if (report.ticketCode == ticketCode) {
        return ReportResult<Report>.success(report);
      }
    }
    return const ReportResult<Report>.failure(
      'Laporan tidak ditemukan atau sudah ditangani guru lain.',
    );
  }

  @override
  Future<ReportResult<List<TeacherThreadSummary>>> teacherThreads() async {
    final List<TeacherThreadSummary> summaries = <TeacherThreadSummary>[];
    for (final Report report in reports) {
      if (!report.isHandled) continue;
      if (!report.isFromChat) continue;
      int lastTeacherIndex = -1;
      for (int i = 0; i < messageList.length; i++) {
        if (messageList[i].isFromTeacher) lastTeacherIndex = i;
      }
      int unread = 0;
      for (int i = lastTeacherIndex + 1; i < messageList.length; i++) {
        if (!messageList[i].isFromTeacher) unread++;
      }
      summaries.add(
        TeacherThreadSummary(
          report: report,
          unreadCount: unread,
          lastMessageAt: messageList.isEmpty
              ? report.lastMessageAt
              : messageList.last.createdAt,
          lastMessagePreview: messageList.isEmpty
              ? report.lastMessagePreview
              : messageList.last.content,
        ),
      );
    }
    return ReportResult<List<TeacherThreadSummary>>.success(summaries);
  }

  @override
  Future<ReportResult<List<TeacherThreadSummary>>> teacherChatThreads() async {
    final List<TeacherThreadSummary> summaries = <TeacherThreadSummary>[];
    for (final Report report in reports) {
      if (!report.isFromChat) continue;
      int lastTeacherIndex = -1;
      for (int i = 0; i < messageList.length; i++) {
        if (messageList[i].isFromTeacher) lastTeacherIndex = i;
      }
      int unread = 0;
      for (int i = lastTeacherIndex + 1; i < messageList.length; i++) {
        if (!messageList[i].isFromTeacher) unread++;
      }
      summaries.add(
        TeacherThreadSummary(
          report: report,
          unreadCount: unread,
          lastMessageAt: messageList.isEmpty
              ? report.lastMessageAt
              : messageList.last.createdAt,
          lastMessagePreview: messageList.isEmpty
              ? report.lastMessagePreview
              : messageList.last.content,
        ),
      );
    }
    return ReportResult<List<TeacherThreadSummary>>.success(summaries);
  }

  @override
  Future<ReportResult<List<TeacherThreadSummary>>>
  teacherMessageThreads() async {
    final List<TeacherThreadSummary> summaries = <TeacherThreadSummary>[];
    for (final Report report in reports) {
      final List<ReportMessage> threadMessages = messageList
          .where((ReportMessage message) => message.reportId == report.id)
          .toList(growable: false);
      if (threadMessages.isEmpty) continue;

      int lastTeacherIndex = -1;
      for (int i = 0; i < threadMessages.length; i++) {
        if (threadMessages[i].isFromTeacher) lastTeacherIndex = i;
      }
      final int unread = threadMessages
          .skip(lastTeacherIndex + 1)
          .where((ReportMessage message) => !message.isFromTeacher)
          .length;
      summaries.add(
        TeacherThreadSummary(
          report: report,
          unreadCount: unread,
          lastMessageAt: threadMessages.last.createdAt,
          lastMessagePreview: threadMessages.last.content,
        ),
      );
    }
    return ReportResult<List<TeacherThreadSummary>>.success(summaries);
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
  Stream<List<Report>> watchMyReports() => myReportsUpdates;

  @override
  Stream<List<TeacherThreadSummary>> watchTeacherThreads() =>
      const Stream<List<TeacherThreadSummary>>.empty();

  @override
  Stream<List<TeacherThreadSummary>> watchTeacherChatThreads() =>
      const Stream<List<TeacherThreadSummary>>.empty();

  @override
  Stream<List<TeacherThreadSummary>> watchTeacherMessageThreads() =>
      const Stream<List<TeacherThreadSummary>>.empty();

  @override
  Stream<List<Report>> watchTeacherChatReports() =>
      const Stream<List<Report>>.empty();

  @override
  Stream<List<ReportMessage>> watchMessages(String reportId) =>
      const Stream<List<ReportMessage>>.empty();

  @override
  Future<ReportResult<ReportEvidence>> saveEvidenceMetadata({
    required String reportId,
    required String storagePath,
    required String fileName,
    required String mimeType,
    required int fileSizeBytes,
  }) async {
    if (failOnSaveEvidence) {
      return const ReportResult<ReportEvidence>.failure(
        'Bukti gagal dicatat.',
      );
    }
    final ReportEvidence evidence = ReportEvidence(
      id: 'ev-${lastSavedEvidence == null ? 1 : 2}',
      reportId: reportId,
      storagePath: storagePath,
      fileName: fileName,
      mimeType: mimeType,
      fileSizeBytes: fileSizeBytes,
      createdAt: DateTime.now(),
    );
    lastSavedEvidence = evidence;
    evidenceList = <ReportEvidence>[...evidenceList, evidence];
    return ReportResult<ReportEvidence>.success(evidence);
  }

  @override
  Future<ReportResult<List<ReportEvidence>>> evidences(String reportId) async {
    return ReportResult<List<ReportEvidence>>.success(
      evidenceList
          .where((ReportEvidence e) => e.reportId == reportId)
          .toList(growable: false),
    );
  }

  @override
  Future<ReportResult<String>> evidenceDownloadUrl(
    String storagePath, {
    int expiresInSeconds = 3600,
  }) async {
    return ReportResult<String>.success(
      'https://example.test/signed/$storagePath',
    );
  }
}
