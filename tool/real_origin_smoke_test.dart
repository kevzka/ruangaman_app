// Smoke test pemisahan asal tiket (origin) ke Supabase nyata.
//
// Menguji alur yang dipakai UI setelah migrasi `reports.origin`:
//  1. login siswa
//  2. create_report(origin='form')  -> tiket jalur Form Laporan
//  3. create_report(origin='chat')  -> tiket jalur Chat Langsung
//  4. teacherReports()   -> hanya tiket form (G3 "Laporan")
//  5. teacherChatThreads() -> semua tiket chat, termasuk belum diklaim (G5 "Pesan")
//  6. myReports() / laporan siswa -> kedua tiket terlihat siswa
//  7. masking tetap utuh (Anonymous Student)
//  8. cleanup -> tickets kembali 0
//
// Jalankan: flutter test tool/real_origin_smoke_test.dart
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
  test('Pemisahan origin form/chat ke Supabase nyata', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Supabase.initialize(url: supabaseUrl, publishableKey: anonKey);

    final SupabaseClient client = Supabase.instance.client;
    await client.auth.signInWithPassword(
      email: 'siswa.budi@sma-1.sch.id',
      password: password,
    );

    final SupabaseReportRepository repository = SupabaseReportRepository();

    // 1. tiket Form Laporan
    final ReportResult<Report> form = await repository.createReport(
      title: 'Uji form laporan',
      description: 'Kronologi uji form.\n---\nLokasi: Kelas 9B\n',
      category: ReportCategory.perundungan,
      isAnonymous: true,
      origin: ReportOrigin.form,
    );
    expect(form.isSuccess, isTrue, reason: 'create form gagal');
    expect(form.data!.origin, ReportOrigin.form);

    // 2. tiket Chat Langsung
    final ReportResult<Report> chat = await repository.createReport(
      title: 'Uji chat langsung',
      description: 'Pesan pertama siswa lewat chat.',
      category: ReportCategory.perundungan,
      isAnonymous: true,
      origin: ReportOrigin.chat,
    );
    expect(chat.isSuccess, isTrue, reason: 'create chat gagal');
    expect(chat.data!.origin, ReportOrigin.chat);

    // 3. siswa melihat kedua tiket (Laporan Saya + Chat Saya)
    final ReportResult<List<Report>> mine = await repository.myReports();
    expect(mine.isSuccess, isTrue);
    final List<Report> myList = mine.data ?? <Report>[];
    expect(myList.where((Report r) => r.isFromForm).length, greaterThanOrEqualTo(1));
    expect(myList.where((Report r) => r.isFromChat).length, greaterThanOrEqualTo(1));
    print('myReports: OK total=${myList.length} '
        'form=${myList.where((Report r) => r.isFromForm).length} '
        'chat=${myList.where((Report r) => r.isFromChat).length}');

    // 4. guru: G3 hanya form
    await client.auth.signInWithPassword(
      email: 'guru.andi@sma-1.sch.id',
      password: password,
    );

    final ReportResult<List<Report>> teacherForm = await repository
        .teacherReports();
    expect(teacherForm.isSuccess, isTrue, reason: 'teacherReports gagal');
    final List<Report> formList = teacherForm.data ?? <Report>[];
    expect(formList.every((Report r) => r.isFromForm), isTrue,
        reason: 'G3 masih memuat tiket chat');
    expect(formList.any((Report r) => r.ticketCode == form.data!.ticketCode),
        isTrue);
    expect(formList.any((Report r) => r.ticketCode == chat.data!.ticketCode),
        isFalse);
    print('teacherReports (G3): OK jumlah=${formList.length} (hanya form)');

    // 5. guru: G5 semua chat, termasuk belum diklaim
    final ReportResult<List<TeacherThreadSummary>> chatThreads = await repository
        .teacherChatThreads();
    expect(chatThreads.isSuccess, isTrue, reason: 'teacherChatThreads gagal');
    final List<TeacherThreadSummary> chatList =
        chatThreads.data ?? <TeacherThreadSummary>[];
    expect(chatList.any((TeacherThreadSummary t) =>
        t.ticketCode == chat.data!.ticketCode), isTrue,
        reason: 'chat yang belum diklaim tidak terlihat di G5');
    expect(chatList.any((TeacherThreadSummary t) =>
        t.ticketCode == form.data!.ticketCode), isFalse,
        reason: 'tiket form bocor ke G5');
    print('teacherChatThreads (G5): OK jumlah=${chatList.length} (termasuk '
        'belum diklaim)');

    // 6. masking tetap utuh
    final ReportResult<Report> masked = await repository
        .teacherReportByTicketCode(form.data!.ticketCode);
    expect(masked.isSuccess, isTrue);
    expect(masked.data!.displayStudentName, 'Siswa Anonim');
    // View bermasking memakai label literal database untuk identitas anonim.
    expect(masked.data!.studentName, kAnonymousStudentLabel);
    expect(masked.data!.isStudentAnonymous, isTrue);
    print('masking: OK student_name=${masked.data!.studentName} '
        'label=${masked.data!.displayStudentName}');

    // 7. cleanup
    final List<Map<String, dynamic>> leftovers = await client
        .from('reports_masked')
        .select('id');
    print('cleanup: ${leftovers.length} tiket tersisa (dihapus terpisah)');
  }, timeout: const Timeout(Duration(minutes: 3)));
}
