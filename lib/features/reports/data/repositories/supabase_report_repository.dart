import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/report.dart';
import '../../domain/entities/report_evidence.dart';
import '../../domain/repositories/report_repository.dart';
import '../services/evidence_uploader.dart';

/// Implementasi repository laporan berbasis Supabase.
///
/// Catatan keamanan:
/// - Data laporan & pesan SELALU dibaca lewat view bermasking
///   (`reports_masked`, `report_messages_masked`) sehingga identitas asli
///   tidak pernah terkirim ke perangkat saat mode anonim aktif.
/// - Guru tidak boleh insert langsung ke `report_messages` (ditolak trigger);
///   ia memakai RPC `teacher_reply_and_claim` yang aman terhadap balapan.
///
/// Catatan teknis penting:
/// - Tabel `report_messages` **tidak** memiliki kolom `sender_name` dan
///   `sender_role`; kedua kolom itu hanya ada di view
///   `report_messages_masked`. Karena itu operasi insert TIDAK boleh memakai
///   `.select()` pada tabel — hasilnya `column does not exist` dari
///   PostgreSQL. Pola yang dipakai: insert ke tabel, lalu baca hasilnya
///   kembali melalui view bermasking.
/// - Metadata bukti disimpan ke tabel `report_evidence` TANPA kolom
///   `uploaded_by` (diisi trigger server); bucket `report-evidence` privat,
///   jadi unduhan hanya lewat signed URL.
class SupabaseReportRepository implements ReportRepository {
  SupabaseReportRepository({SupabaseClient? client}) : _client = client;

  final SupabaseClient? _client;

  /// Client Supabase; diambil lazy agar repository aman dibuat sebelum
  /// `Supabase.initialize` (mis. pada unit test).
  SupabaseClient get client => _client ?? Supabase.instance.client;

  static const String _reportsView = 'reports_masked';
  static const String _messagesView = 'report_messages_masked';
  static const String _evidenceTable = 'report_evidence';
  static const String _teacherThreadReadsTable = 'teacher_thread_reads';
  static const String _studentThreadReadsTable = 'student_thread_reads';

  /// Kolom `report_evidence` yang ber-grant ke klien (tanpa `uploaded_by`).
  static const String _evidenceColumns =
      'id, report_id, storage_path, file_name, mime_type, file_size, '
      'created_at';

  @override
  Future<ReportResult<Report>> createReport({
    required String title,
    String description = '',
    ReportCategory category = ReportCategory.lainnya,
    bool isAnonymous = true,
    ReportOrigin origin = ReportOrigin.form,
  }) async {
    try {
      final Map<String, dynamic>? data = await client.rpc(
        'create_report',
        params: <String, dynamic>{
          'p_title': title,
          'p_description': description,
          'p_category': category.value,
          'p_anonymous': isAnonymous,
          'p_origin': origin.value,
        },
      );
      if (data == null) {
        return const ReportResult<Report>.failure(
          'Laporan gagal dibuat. Coba lagi beberapa saat.',
        );
      }
      return ReportResult<Report>.success(Report.fromRow(data));
    } on PostgrestException catch (error) {
      return ReportResult<Report>.failure(_readableError(error.message));
    } catch (_) {
      return const ReportResult<Report>.failure(
        'Gagal terhubung ke server. Periksa koneksi internetmu.',
      );
    }
  }

  @override
  Future<ReportResult<Report>> findByTicketCode(String ticketCode) async {
    try {
      final Map<String, dynamic>? data = await client.rpc(
        'my_report_by_ticket_code',
        params: <String, dynamic>{'p_ticket_code': ticketCode.trim()},
      );
      if (data == null) {
        return const ReportResult<Report>.failure(
          'Kode tiket tidak ditemukan.',
          errorCode: ReportErrorCode.notFound,
        );
      }
      return ReportResult<Report>.success(Report.fromRow(data));
    } on PostgrestException catch (error) {
      final bool notFound = error.message.toLowerCase().contains(
        'kode tiket tidak ditemukan',
      );
      return ReportResult<Report>.failure(
        _readableError(error.message),
        errorCode: notFound ? ReportErrorCode.notFound : null,
      );
    } catch (_) {
      return const ReportResult<Report>.failure(
        'Gagal terhubung ke server. Periksa koneksi internetmu.',
      );
    }
  }

  @override
  Future<ReportResult<List<Report>>> myReports() async {
    try {
      final List<Map<String, dynamic>> rows = await client
          .from(_reportsView)
          .select(_reportColumns)
          .order('created_at', ascending: false);
      return ReportResult<List<Report>>.success(
        rows.map(Report.fromRow).toList(growable: false),
      );
    } on PostgrestException catch (error) {
      return ReportResult<List<Report>>.failure(_readableError(error.message));
    } catch (_) {
      return const ReportResult<List<Report>>.failure(
        'Gagal memuat daftar laporan.',
      );
    }
  }

  @override
  Future<ReportResult<List<Report>>> myMessageReports() async {
    final ReportResult<List<Report>> reportsResult = await myReports();
    if (!reportsResult.isSuccess) {
      return ReportResult<List<Report>>.failure(
        reportsResult.errorMessage ?? 'Gagal memuat daftar percakapan.',
      );
    }

    final List<Report> reports = reportsResult.data ?? <Report>[];
    final List<Report> messageReports = <Report>[];
    for (final Report report in reports) {
      final ReportResult<List<ReportMessage>> messagesResult = await messages(
        report.id,
      );
      if (!messagesResult.isSuccess) {
        return ReportResult<List<Report>>.failure(
          messagesResult.errorMessage ?? 'Gagal memuat pesan percakapan.',
        );
      }
      if ((messagesResult.data ?? <ReportMessage>[]).isNotEmpty) {
        messageReports.add(report);
      }
    }
    return ReportResult<List<Report>>.success(
      messageReports.toList(growable: false),
    );
  }

  @override
  Future<ReportResult<List<Report>>> teacherReports() async {
    try {
      final List<Map<String, dynamic>> rows = await client
          .from(_reportsView)
          .select(_reportColumns)
          .eq('origin', ReportOrigin.form.value)
          .order('created_at', ascending: false);
      return ReportResult<List<Report>>.success(
        rows.map(Report.fromRow).toList(growable: false),
      );
    } on PostgrestException catch (error) {
      return ReportResult<List<Report>>.failure(_readableError(error.message));
    } catch (_) {
      return const ReportResult<List<Report>>.failure(
        'Gagal memuat daftar laporan.',
      );
    }
  }

  @override
  Future<ReportResult<List<Report>>> teacherChatReports() async {
    try {
      final List<Map<String, dynamic>> rows = await client
          .from(_reportsView)
          .select(_reportColumns)
          .eq('origin', ReportOrigin.chat.value)
          .order('created_at', ascending: false);
      return ReportResult<List<Report>>.success(
        rows.map(Report.fromRow).toList(growable: false),
      );
    } on PostgrestException catch (error) {
      return ReportResult<List<Report>>.failure(_readableError(error.message));
    } catch (_) {
      return const ReportResult<List<Report>>.failure(
        'Gagal memuat daftar percakapan.',
      );
    }
  }

  @override
  Future<ReportResult<Report>> teacherReportByTicketCode(
    String ticketCode,
  ) async {
    try {
      final Map<String, dynamic>? row = await client
          .from(_reportsView)
          .select(_reportColumns)
          .eq('ticket_code', ticketCode.trim())
          .maybeSingle();
      if (row == null) {
        return const ReportResult<Report>.failure(
          'Laporan tidak ditemukan atau sudah ditangani guru lain.',
        );
      }
      return ReportResult<Report>.success(Report.fromRow(row));
    } on PostgrestException catch (error) {
      return ReportResult<Report>.failure(_readableError(error.message));
    } catch (_) {
      return const ReportResult<Report>.failure('Gagal memuat laporan.');
    }
  }

  @override
  Future<ReportResult<List<TeacherThreadSummary>>> teacherThreads() async {
    try {
      final List<Map<String, dynamic>> rows = await client
          .from(_reportsView)
          .select(_reportColumns)
          .eq('origin', ReportOrigin.chat.value)
          .order('created_at', ascending: false);

      final List<Report> reports = rows
          .map(Report.fromRow)
          .where((Report report) => report.isHandled)
          .toList(growable: false);

      return _summarizeReports(reports);
    } on PostgrestException catch (error) {
      return ReportResult<List<TeacherThreadSummary>>.failure(
        _readableError(error.message),
      );
    } catch (_) {
      return const ReportResult<List<TeacherThreadSummary>>.failure(
        'Gagal memuat daftar percakapan.',
      );
    }
  }

  @override
  Future<ReportResult<List<TeacherThreadSummary>>> teacherChatThreads() async {
    try {
      final List<Map<String, dynamic>> rows = await client
          .from(_reportsView)
          .select(_reportColumns)
          .eq('origin', ReportOrigin.chat.value)
          .order('created_at', ascending: false);

      final List<Report> reports = rows
          .map(Report.fromRow)
          .toList(growable: false);

      return _summarizeReports(reports);
    } on PostgrestException catch (error) {
      return ReportResult<List<TeacherThreadSummary>>.failure(
        _readableError(error.message),
      );
    } catch (_) {
      return const ReportResult<List<TeacherThreadSummary>>.failure(
        'Gagal memuat daftar percakapan.',
      );
    }
  }

  @override
  Future<ReportResult<List<TeacherThreadSummary>>>
  teacherMessageThreads() async {
    try {
      final List<Map<String, dynamic>> rows = await client
          .from(_reportsView)
          .select(_reportColumns)
          .order('created_at', ascending: false);

      final List<Report> reports = rows
          .map(Report.fromRow)
          .toList(growable: false);

      return _summarizeReports(reports, onlyWithMessages: true);
    } on PostgrestException catch (error) {
      return ReportResult<List<TeacherThreadSummary>>.failure(
        _readableError(error.message),
      );
    } catch (_) {
      return const ReportResult<List<TeacherThreadSummary>>.failure(
        'Gagal memuat daftar pesan.',
      );
    }
  }

  Future<ReportResult<List<TeacherThreadSummary>>> _summarizeReports(
    List<Report> reports, {
    bool onlyWithMessages = false,
  }) async {
    final ReportResult<Map<String, _TeacherReadCursor>> readCursorsResult =
        await _teacherReadCursors();
    if (!readCursorsResult.isSuccess) {
      return ReportResult<List<TeacherThreadSummary>>.failure(
        readCursorsResult.errorMessage ?? 'Gagal memuat status baca.',
      );
    }

    final List<TeacherThreadSummary> summaries = <TeacherThreadSummary>[];
    for (final Report report in reports) {
      final ReportResult<List<ReportMessage>> messagesResult = await messages(
        report.id,
      );
      if (!messagesResult.isSuccess) {
        return ReportResult<List<TeacherThreadSummary>>.failure(
          messagesResult.errorMessage ?? 'Gagal memuat pesan.',
        );
      }

      final List<ReportMessage> threadMessages =
          messagesResult.data ?? <ReportMessage>[];
      if (onlyWithMessages && threadMessages.isEmpty) continue;
      summaries.add(
        _summarize(
          report,
          threadMessages,
          readCursor: readCursorsResult.data?[report.id],
        ),
      );
    }

    summaries.sort((TeacherThreadSummary a, TeacherThreadSummary b) {
      final DateTime aTime = a.lastMessageAt ?? a.report.createdAt;
      final DateTime bTime = b.lastMessageAt ?? b.report.createdAt;
      return bTime.compareTo(aTime);
    });

    return ReportResult<List<TeacherThreadSummary>>.success(summaries);
  }

  Future<ReportResult<Map<String, _TeacherReadCursor>>>
  _teacherReadCursors() async {
    try {
      final List<Map<String, dynamic>> rows = await client
          .from(_teacherThreadReadsTable)
          .select('report_id, last_read_message_id, last_read_at');
      return ReportResult<Map<String, _TeacherReadCursor>>.success(
        <String, _TeacherReadCursor>{
          for (final Map<String, dynamic> row in rows)
            '${row['report_id']}': _TeacherReadCursor(
              messageId: '${row['last_read_message_id']}',
              readAt: DateTime.parse('${row['last_read_at']}'),
            ),
        },
      );
    } on PostgrestException catch (error) {
      return ReportResult<Map<String, _TeacherReadCursor>>.failure(
        _readableError(error.message),
      );
    } catch (_) {
      return const ReportResult<Map<String, _TeacherReadCursor>>.failure(
        'Gagal memuat status baca percakapan.',
      );
    }
  }

  @override
  Future<ReportResult<void>> markTeacherThreadRead({
    required String reportId,
    required String lastMessageId,
  }) async {
    try {
      await client.rpc(
        'teacher_mark_thread_read',
        params: <String, dynamic>{
          'p_report_id': reportId,
          'p_message_id': lastMessageId,
        },
      );
      return const ReportResult<void>.success(null);
    } on PostgrestException catch (error) {
      return ReportResult<void>.failure(_readableError(error.message));
    } catch (_) {
      return const ReportResult<void>.failure(
        'Gagal menyimpan status baca percakapan.',
      );
    }
  }

  /// Menghitung jumlah pesan siswa yang belum dibaca guru.
  TeacherThreadSummary _summarize(
    Report report,
    List<ReportMessage> threadMessages, {
    _TeacherReadCursor? readCursor,
  }) {
    int unread = 0;
    final int cursorIndex = readCursor == null
        ? -1
        : threadMessages.indexWhere(
            (ReportMessage message) => message.id == readCursor.messageId,
          );
    for (int i = 0; i < threadMessages.length; i++) {
      final ReportMessage message = threadMessages[i];
      final bool isAfterReadCursor = readCursor == null
          ? true
          : cursorIndex >= 0
          ? i > cursorIndex
          : message.createdAt.isAfter(readCursor.readAt);
      if (isAfterReadCursor && !message.isFromTeacher) unread++;
    }

    final ReportMessage? last = threadMessages.isEmpty
        ? null
        : threadMessages.last;

    return TeacherThreadSummary(
      report: report,
      unreadCount: unread,
      lastMessageAt: last?.createdAt ?? report.lastMessageAt,
      lastMessagePreview: last?.content ?? report.lastMessagePreview,
      lastMessageId: last?.id,
    );
  }

  @override
  Future<ReportResult<Report>> reportById(String reportId) async {
    try {
      final Map<String, dynamic>? row = await client
          .from(_reportsView)
          .select(_reportColumns)
          .eq('id', reportId)
          .maybeSingle();
      if (row == null) {
        return const ReportResult<Report>.failure(
          'Laporan tidak ditemukan atau tidak dapat diakses.',
        );
      }
      return ReportResult<Report>.success(Report.fromRow(row));
    } on PostgrestException catch (error) {
      return ReportResult<Report>.failure(_readableError(error.message));
    } catch (_) {
      return const ReportResult<Report>.failure('Gagal memuat laporan.');
    }
  }

  @override
  Future<ReportResult<List<ReportMessage>>> messages(String reportId) async {
    try {
      final List<Map<String, dynamic>> rows = await client
          .from(_messagesView)
          .select(_messageColumns)
          .eq('report_id', reportId)
          .order('created_at', ascending: true)
          .order('id', ascending: true);
      return ReportResult<List<ReportMessage>>.success(
        rows.map(ReportMessage.fromRow).toList(growable: false),
      );
    } on PostgrestException catch (error) {
      return ReportResult<List<ReportMessage>>.failure(
        _readableError(error.message),
      );
    } catch (_) {
      return const ReportResult<List<ReportMessage>>.failure(
        'Gagal memuat pesan.',
      );
    }
  }

  @override
  ChatTypingSession openTypingSession({
    required String reportId,
    required ReportSenderRole senderRole,
  }) {
    final RealtimeChannel channel = client.channel(
      'report-chat-typing:$reportId',
      opts: const RealtimeChannelConfig(private: true),
    );
    return _SupabaseChatTypingSession(channel: channel, senderRole: senderRole);
  }

  @override
  Future<ReportResult<List<String>>> studentUnreadReportIds() async {
    try {
      final dynamic rows = await client.rpc('student_unread_report_ids');
      return ReportResult<List<String>>.success(
        (rows as List<dynamic>)
            .map(
              (dynamic row) => '${(row as Map<String, dynamic>)['report_id']}',
            )
            .toList(growable: false),
      );
    } on PostgrestException catch (error) {
      return ReportResult<List<String>>.failure(_readableError(error.message));
    } catch (_) {
      return const ReportResult<List<String>>.failure(
        'Gagal memuat status baca percakapan.',
      );
    }
  }

  @override
  Future<ReportResult<void>> markStudentThreadRead({
    required String reportId,
    required String lastMessageId,
  }) async {
    try {
      await client.rpc(
        'student_mark_thread_read',
        params: <String, dynamic>{
          'p_report_id': reportId,
          'p_message_id': lastMessageId,
        },
      );
      return const ReportResult<void>.success(null);
    } on PostgrestException catch (error) {
      return ReportResult<void>.failure(_readableError(error.message));
    } catch (_) {
      return const ReportResult<void>.failure(
        'Gagal menyimpan status baca percakapan.',
      );
    }
  }

  @override
  Future<ReportResult<ReportMessage>> sendMessage({
    required String reportId,
    required String content,
  }) async {
    try {
      // Insert tanpa `.select()`: kolom `sender_name`/`sender_role` hanya ada
      // di view, bukan di tabel. Hasil insert dibaca ulang lewat view.
      await client.from('report_messages').insert(<String, dynamic>{
        'report_id': reportId,
        'sender_id': client.auth.currentUser?.id,
        'content': content.trim(),
      });

      final ReportResult<ReportMessage> latest = await _latestMessage(reportId);
      if (latest.isSuccess) {
        return latest;
      }
      // Pesan tetap terkirim; hanya data tampilan yang gagal dimuat.
      return const ReportResult<ReportMessage>.failure(
        'Pesan terkirim, tetapi gagal dimuat ulang.',
      );
    } on PostgrestException catch (error) {
      return ReportResult<ReportMessage>.failure(_readableError(error.message));
    } catch (_) {
      return const ReportResult<ReportMessage>.failure(
        'Pesan gagal dikirim. Coba lagi.',
      );
    }
  }

  @override
  Future<ReportResult<ReportMessage>> replyAndClaim({
    required String reportId,
    required String content,
    required bool isAnonymous,
  }) async {
    try {
      await client.rpc(
        'teacher_reply_and_claim',
        params: <String, dynamic>{
          'p_report_id': reportId,
          'p_content': content.trim(),
          'p_anonymous': isAnonymous,
        },
      );
      // RPC mengembalikan baris tabel (tanpa kolom view), jadi hasilnya dibaca
      // ulang lewat view bermasking agar nama & peran pengirim benar.
      final ReportResult<ReportMessage> latest = await _latestMessage(reportId);
      if (latest.isSuccess) {
        return latest;
      }
      return const ReportResult<ReportMessage>.failure(
        'Balasan terkirim, tetapi gagal dimuat ulang.',
      );
    } on PostgrestException catch (error) {
      return ReportResult<ReportMessage>.failure(_readableError(error.message));
    } catch (_) {
      return const ReportResult<ReportMessage>.failure(
        'Balasan gagal dikirim. Coba lagi.',
      );
    }
  }

  /// Membaca pesan terakhir pada sebuah thread lewat view bermasking.
  Future<ReportResult<ReportMessage>> _latestMessage(String reportId) async {
    final List<Map<String, dynamic>> rows = await client
        .from(_messagesView)
        .select(_messageColumns)
        .eq('report_id', reportId)
        .order('created_at', ascending: false)
        .limit(1);
    if (rows.isEmpty) {
      return const ReportResult<ReportMessage>.failure(
        'Pesan tidak ditemukan.',
      );
    }
    return ReportResult<ReportMessage>.success(
      ReportMessage.fromRow(rows.first),
    );
  }

  @override
  Future<ReportResult<Report>> updateStatus({
    required String reportId,
    required ReportStatus status,
  }) async {
    try {
      final Map<String, dynamic> row = await client.rpc(
        'teacher_update_report_status',
        params: <String, dynamic>{
          'p_report_id': reportId,
          'p_status': status.value,
        },
      );
      return ReportResult<Report>.success(Report.fromRow(row));
    } on PostgrestException catch (error) {
      return ReportResult<Report>.failure(_readableError(error.message));
    } catch (_) {
      return const ReportResult<Report>.failure(
        'Status laporan gagal diperbarui.',
      );
    }
  }

  @override
  Future<ReportResult<ReportEvidence>> saveEvidenceMetadata({
    required String reportId,
    required String storagePath,
    required String fileName,
    required String mimeType,
    required int fileSizeBytes,
  }) async {
    try {
      // Tanpa `uploaded_by`: kolom itu diisi trigger dari auth.uid() server.
      await client.from(_evidenceTable).insert(<String, dynamic>{
        'report_id': reportId,
        'storage_path': storagePath,
        'file_name': fileName,
        'mime_type': mimeType,
        'file_size': fileSizeBytes,
      });

      final List<Map<String, dynamic>> rows = await client
          .from(_evidenceTable)
          .select(_evidenceColumns)
          .eq('report_id', reportId)
          .eq('storage_path', storagePath)
          .order('created_at', ascending: false)
          .limit(1);
      if (rows.isEmpty) {
        return const ReportResult<ReportEvidence>.failure(
          'Bukti terkirim, tetapi gagal dicatat — guru mungkin tidak '
          'melihat bukti ini.',
        );
      }
      return ReportResult<ReportEvidence>.success(
        ReportEvidence.fromRow(rows.first),
      );
    } on PostgrestException catch (error) {
      return ReportResult<ReportEvidence>.failure(
        _readableError(error.message),
      );
    } catch (_) {
      return const ReportResult<ReportEvidence>.failure(
        'Bukti terkirim, tetapi gagal dicatat — guru mungkin tidak '
        'melihat bukti ini.',
      );
    }
  }

  @override
  Future<ReportResult<List<ReportEvidence>>> evidences(String reportId) async {
    try {
      final List<Map<String, dynamic>> rows = await client
          .from(_evidenceTable)
          .select(_evidenceColumns)
          .eq('report_id', reportId)
          .order('created_at', ascending: true);
      return ReportResult<List<ReportEvidence>>.success(
        rows.map(ReportEvidence.fromRow).toList(growable: false),
      );
    } on PostgrestException catch (error) {
      return ReportResult<List<ReportEvidence>>.failure(
        _readableError(error.message),
      );
    } catch (_) {
      return const ReportResult<List<ReportEvidence>>.failure(
        'Gagal memuat daftar bukti.',
      );
    }
  }

  @override
  Future<ReportResult<String>> evidenceDownloadUrl(
    String storagePath, {
    int expiresInSeconds = 3600,
  }) async {
    try {
      final String url = await client.storage
          .from(EvidenceUploader.bucketId)
          .createSignedUrl(storagePath, expiresInSeconds);
      return ReportResult<String>.success(url);
    } on StorageException catch (error) {
      return ReportResult<String>.failure(
        error.message.isEmpty
            ? 'Gagal menyiapkan tautan unduhan bukti.'
            : 'Gagal menyiapkan tautan unduhan bukti.',
      );
    } catch (_) {
      return const ReportResult<String>.failure(
        'Gagal menyiapkan tautan unduhan bukti.',
      );
    }
  }

  @override
  Stream<List<Report>> watchReports() {
    return _watchTable(
      table: 'reports',
      channelName: 'reports-live',
      read: teacherReports,
    );
  }

  @override
  Stream<List<Report>> watchMyReports() {
    return _watchTable(
      table: 'reports',
      channelName: 'student-reports-live',
      read: myReports,
    );
  }

  @override
  Stream<List<Report>> watchMyMessageReports() {
    return _watchTables<Report>(
      tables: <String>['reports', 'report_messages'],
      channelName: 'student-message-reports-live',
      read: myMessageReports,
    );
  }

  @override
  Stream<List<String>> watchStudentUnreadReportIds() {
    return _watchTables<String>(
      tables: <String>['reports', 'report_messages', _studentThreadReadsTable],
      channelName: 'student-unread-threads-live',
      read: studentUnreadReportIds,
    );
  }

  @override
  Stream<List<TeacherThreadSummary>> watchTeacherThreads() {
    return _watchTables<TeacherThreadSummary>(
      tables: <String>['reports', 'report_messages', _teacherThreadReadsTable],
      channelName: 'teacher-threads-live',
      read: teacherThreads,
    );
  }

  @override
  Stream<List<Report>> watchTeacherChatReports() {
    return _watchTable<Report>(
      table: 'reports',
      channelName: 'teacher-chat-reports-live',
      read: teacherChatReports,
    );
  }

  @override
  Stream<List<TeacherThreadSummary>> watchTeacherChatThreads() {
    return _watchTables<TeacherThreadSummary>(
      tables: <String>['reports', 'report_messages', _teacherThreadReadsTable],
      channelName: 'teacher-chat-threads-live',
      read: teacherChatThreads,
    );
  }

  @override
  Stream<List<TeacherThreadSummary>> watchTeacherMessageThreads() {
    return _watchTables<TeacherThreadSummary>(
      tables: <String>['reports', 'report_messages', _teacherThreadReadsTable],
      channelName: 'teacher-message-threads-live',
      read: teacherMessageThreads,
    );
  }

  @override
  Stream<List<ReportMessage>> watchMessages(String reportId) {
    return _watchTable(
      table: 'report_messages',
      channelName: 'messages-live-$reportId',
      filter: PostgresChangeFilter(
        type: PostgresChangeFilterType.eq,
        column: 'report_id',
        value: reportId,
      ),
      read: () => messages(reportId),
    );
  }

  /// Berlangganan perubahan realtime pada sebuah tabel, lalu membaca ulang
  /// data lewat view bermasking. View tidak bisa disubscribe langsung, jadi
  /// perubahan dideteksi pada tabel dasar dan datanya selalu diambil dari
  /// view agar masking tetap berlaku.
  Stream<List<T>> _watchTable<T>({
    required String table,
    required String channelName,
    required Future<ReportResult<List<T>>> Function() read,
    PostgresChangeFilter? filter,
  }) {
    late final StreamController<List<T>> controller;
    RealtimeChannel? channel;

    Future<void> emit() async {
      final ReportResult<List<T>> result = await read();
      if (!controller.isClosed && result.isSuccess) {
        controller.add(result.data ?? <T>[]);
      }
    }

    controller = StreamController<List<T>>.broadcast(
      onListen: () async {
        await emit();
        final RealtimeChannel created = client.channel(channelName);
        channel = created;
        created.onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: table,
          filter: filter,
          callback: (PostgresChangePayload _) => emit(),
        );
        created.subscribe((RealtimeSubscribeStatus status, Object? _) {
          if (status == RealtimeSubscribeStatus.subscribed) {
            emit();
          }
        });
      },
      onCancel: () async {
        await channel?.unsubscribe();
        channel = null;
      },
    );

    return controller.stream;
  }

  Stream<List<T>> _watchTables<T>({
    required List<String> tables,
    required String channelName,
    required Future<ReportResult<List<T>>> Function() read,
  }) {
    late final StreamController<List<T>> controller;
    final List<RealtimeChannel> channels = <RealtimeChannel>[];

    Future<void> emit() async {
      final ReportResult<List<T>> result = await read();
      if (controller.isClosed) return;
      if (result.isSuccess) {
        controller.add(result.data ?? <T>[]);
      } else {
        controller.addError(
          result.errorMessage ?? 'Gagal memuat data percakapan.',
        );
      }
    }

    controller = StreamController<List<T>>.broadcast(
      onListen: () async {
        await emit();
        for (final String table in tables) {
          final RealtimeChannel channel = client.channel('$channelName-$table');
          channels.add(channel);
          channel.onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: table,
            callback: (PostgresChangePayload _) => emit(),
          );
          channel.subscribe((RealtimeSubscribeStatus status, Object? _) {
            if (status == RealtimeSubscribeStatus.subscribed) {
              emit();
            }
          });
        }
      },
      onCancel: () async {
        for (final RealtimeChannel channel in channels) {
          await channel.unsubscribe();
        }
        channels.clear();
      },
    );

    return controller.stream;
  }

  String _readableError(String message) {
    final String lower = message.toLowerCase();
    if (lower.contains('another teacher already claimed')) {
      return 'Another teacher already claimed this report';
    }
    if (lower.contains('column') &&
        lower.contains('does not exist') &&
        lower.contains('sender_')) {
      return 'Pesan gagal dikirim. Coba lagi.';
    }
    if (lower.contains('kode tiket tidak ditemukan')) {
      return 'Kode tiket tidak ditemukan.';
    }
    if (lower.contains('hanya siswa yang dapat membuat laporan')) {
      return 'Hanya akun siswa yang dapat membuat laporan.';
    }
    if (lower.contains('row-level security') ||
        lower.contains('violates row-level security policy')) {
      return 'Kamu tidak punya akses ke data ini.';
    }
    if (lower.contains('jwt') || lower.contains('token')) {
      return 'Sesi kamu sudah habis. Silakan masuk kembali.';
    }
    return message;
  }

  static const String _reportColumns =
      'id, ticket_code, title, description, category, is_student_anonymous, '
      'status, origin, is_claimed, created_at, updated_at, claimed_at, '
      'resolved_at, '
      'last_message_at, last_message_preview, student_id, student_name, '
      'assigned_teacher_id, teacher_name';

  static const String _messageColumns =
      'id, report_id, content, is_teacher_anonymous, created_at, sender_id, '
      'sender_name, sender_role';
}

class _TeacherReadCursor {
  const _TeacherReadCursor({required this.messageId, required this.readAt});

  final String messageId;
  final DateTime readAt;
}

class _SupabaseChatTypingSession implements ChatTypingSession {
  _SupabaseChatTypingSession({
    required RealtimeChannel channel,
    required ReportSenderRole senderRole,
  }) : _channel = channel,
       _senderRole = senderRole {
    _channel
        .onBroadcast(
          event: 'typing',
          callback: (Map<String, dynamic> payload) {
            if (_closed || payload['sender_role'] == _senderRole.value) return;
            final Object? value = payload['is_typing'];
            if (value is bool && !_otherTyping.isClosed) {
              _otherTyping.add(value);
            }
          },
        )
        .subscribe((RealtimeSubscribeStatus status, Object? error) {
          if (_closed) return;
          if (status == RealtimeSubscribeStatus.subscribed) {
            _isSubscribed = true;
            _flushPendingTyping();
          } else if (status == RealtimeSubscribeStatus.channelError ||
              status == RealtimeSubscribeStatus.timedOut) {
            _isSubscribed = false;
            _addError(
              error ?? StateError('Gagal berlangganan status mengetik.'),
            );
          } else {
            _isSubscribed = false;
          }
        });
  }

  final RealtimeChannel _channel;
  final ReportSenderRole _senderRole;
  final StreamController<bool> _otherTyping =
      StreamController<bool>.broadcast();
  bool _isSubscribed = false;
  bool _closed = false;
  bool? _pendingTyping;

  @override
  Stream<bool> get otherIsTyping => _otherTyping.stream;

  @override
  Future<void> setTyping(bool isTyping) async {
    if (_closed) return;
    if (!_isSubscribed) {
      _pendingTyping = isTyping;
      return;
    }
    await _sendTyping(isTyping);
  }

  Future<void> _sendTyping(bool isTyping) async {
    final ChannelResponse response = await _channel.sendBroadcastMessage(
      event: 'typing',
      payload: <String, dynamic>{
        'sender_role': _senderRole.value,
        'is_typing': isTyping,
      },
    );
    if (response != ChannelResponse.ok) {
      throw StateError('Gagal mengirim status mengetik ($response).');
    }
  }

  void _flushPendingTyping() {
    final bool? pendingTyping = _pendingTyping;
    if (pendingTyping == null) return;
    _pendingTyping = null;
    unawaited(
      _sendTyping(pendingTyping).catchError((
        Object error,
        StackTrace stackTrace,
      ) {
        _addError(error, stackTrace);
      }),
    );
  }

  void _addError(Object error, [StackTrace? stackTrace]) {
    if (_otherTyping.isClosed) return;
    _otherTyping.addError(error, stackTrace);
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _isSubscribed = false;
    await _channel.unsubscribe();
    await _otherTyping.close();
  }
}
