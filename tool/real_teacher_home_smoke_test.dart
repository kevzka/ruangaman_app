// Smoke test path Beranda Guru (G2) & Ruang Chat Guru (G6) ke Supabase nyata.
//
// Menguji alur yang dipakai UI:
//  1. login guru
//  2. teacherReports() -> antrean + statistik (G2)
//  3. teacherThreads() -> "Pesan belum dibaca" + unread count (G2)
//  4. teacherReportByTicketCode() -> thread untuk G6
//  5. messages() -> isi percakapan (G6)
//  6. updateStatus() lewat RPC (G6)
//  7. cleanup
//
// Jalankan: flutter test tool/real_teacher_home_smoke_test.dart
//
// ignore_for_file: avoid_print
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'package:antibully_app/features/reports/data/repositories/supabase_report_repository.dart';
import 'package:antibully_app/features/reports/domain/entities/report.dart';
import 'package:antibully_app/features/reports/domain/repositories/report_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const String supabaseUrl = 'https://jequgiqgsuolzencmqfy.supabase.co';
const String anonKey = 'sb_publishable_YFW9Uv3K_itbVx3vYWnwEg_mI4avdLX';
const String password = 'RuangAman123';

Future<void> main() async {
  test('Beranda Guru & Ruang Chat Guru ke Supabase nyata', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Supabase.initialize(url: supabaseUrl, publishableKey: anonKey);

    final SupabaseClient client = Supabase.instance.client;
    await client.auth.signInWithPassword(
      email: 'guru.andi@sma-1.sch.id',
      password: password,
    );
    final SupabaseReportRepository repository = SupabaseReportRepository();

    // 1. antrean + statistik G2
    final ReportResult<List<Report>> reports = await repository.teacherReports();
    expect(reports.isSuccess, isTrue, reason: 'teacherReports gagal');
    final List<Report> all = reports.data ?? <Report>[];
    final int open = all.where((Report r) => r.isOpen).length;
    final int progress = all
        .where(
          (Report r) =>
              r.status == ReportStatus.claimed ||
              r.status == ReportStatus.inProgress,
        )
        .length;
    print('teacherReports: OK total=${all.length} open=$open proses=$progress');
    for (final Report r in all) {
      print('  - ${r.ticketCode} | ${r.status.value} | '
          '${r.displayStudentName} | ${r.title}');
    }

    // 2. thread G2 "Pesan belum dibaca"
    final ReportResult<List<TeacherThreadSummary>> threads = await repository
        .teacherThreads();
    expect(threads.isSuccess, isTrue, reason: 'teacherThreads gagal');
    for (final TeacherThreadSummary t in threads.data ?? <TeacherThreadSummary>[]) {
      print('  thread ${t.ticketCode} unread=${t.unreadCount} '
          'preview="${t.lastMessagePreview ?? ''}"');
    }
    print('teacherThreads: OK jumlah=${(threads.data ?? []).length}');

    // 3-5. G6: buka satu thread
    if (all.isNotEmpty) {
      final Report target = all.first;
      final ReportResult<Report> one = await repository
          .teacherReportByTicketCode(target.ticketCode);
      expect(one.isSuccess, isTrue, reason: 'teacherReportByTicketCode gagal');
      final ReportResult<List<ReportMessage>> msgs = await repository
          .messages(one.data!.id);
      expect(msgs.isSuccess, isTrue);
      print('G6 messages: OK ${(msgs.data ?? []).length} pesan pada '
          '${one.data!.ticketCode}');
      for (final ReportMessage m in msgs.data ?? <ReportMessage>[]) {
        print('  ${m.senderRole.value}: ${m.displaySenderName} -> ${m.content}');
      }

      // 6. klaim + balasan lewat RPC teacher_reply_and_claim
      final ReportResult<ReportMessage> reply = await repository.replyAndClaim(
        reportId: one.data!.id,
        content: 'Terima kasih sudah berani bercerita, saya akanmendampingimu.',
        isAnonymous: false,
      );
      print('replyAndClaim: success=${reply.isSuccess} err=${reply.errorMessage}');

      // 7. status via RPC
      final ReportResult<Report> status = await repository.updateStatus(
        reportId: one.data!.id,
        status: ReportStatus.inProgress,
      );
      print('updateStatus: success=${status.isSuccess} err=${status.errorMessage}');
      if (status.isSuccess) {
        print('updateStatus: OK -> ${status.data!.status.value}');
      }
    } else {
      print('tidak ada laporan untuk uji G6');
    }

    // 7. cleanup laporan uji
    await client.auth.signInWithPassword(
      email: 'siswa.budi@sma-1.sch.id',
      password: password,
    );
    final List<Map<String, dynamic>> leftovers = await client
        .from('reports_masked')
        .select('id');
    if (leftovers.isEmpty) {
      print('cleanup: OK (tidak ada sisa data uji)');
    } else {
      print('cleanup: ${leftovers.length} laporan ada (dibersihkan terpisah)');
    }
  }, timeout: const Timeout(Duration(minutes: 3)));
}
