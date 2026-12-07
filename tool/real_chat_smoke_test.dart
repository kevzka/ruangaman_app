// Smoke test end-to-end memakai repository Flutter yang sungguhan
// (SupabaseReportRepository) terhadap Supabase nyata.
//
// Menguji jalur yang dipakai UI:
//  1. login siswa
//  2. createReport -> laporan + kode tiket
//  3. sendMessage (POLA BARU: insert tanpa select kolom view)
//  4. messages() -> baca lewat view bermasking, pastikan sender_name terisi
//  5. guru klaim via replyAndClaim, pastikan pesan guru terbaca siswa
//  6. cleanup
//
// Jalankan: flutter test test/integration/real_chat_smoke_test.dart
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
  test('chat siswa + guru ke Supabase nyata', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: anonKey,
    );

    final SupabaseClient client = Supabase.instance.client;
    final AuthResponse response = await client.auth.signInWithPassword(
      email: 'siswa.budi@sma-1.sch.id',
      password: password,
    );
    expect(response.user, isNotNull, reason: 'login siswa gagal');
    print('login siswa: OK');

    final SupabaseReportRepository repository = SupabaseReportRepository();

    // 2. buat laporan
    final ReportResult<Report> created = await repository.createReport(
      title: 'Smoke test repository nyata',
      description: 'Dibuat oleh integration test',
      category: ReportCategory.perundungan,
      isAnonymous: true,
    );
    expect(created.isSuccess, isTrue, reason: 'createReport gagal');
    final Report report = created.data!;
    print('createReport: OK ${report.ticketCode}');

    // 3. kirim pesan (pola yang sebelumnya error 42703)
    final ReportResult<ReportMessage> sent = await repository.sendMessage(
      reportId: report.id,
      content: 'Halo Bu Rina, saya butuh bantuan.',
    );
    expect(
      sent.isSuccess,
      isTrue,
      reason: 'sendMessage gagal: ${sent.errorMessage}',
    );
    expect(sent.data!.content, contains('butuh bantuan'));
    expect(sent.data!.senderRole, ReportSenderRole.siswa);
    expect(sent.data!.displaySenderName, 'Siswa Anonim');
    print('sendMessage: OK (${sent.data!.displaySenderName})');

    // 4. baca pesan lewat view bermasking
    final ReportResult<List<ReportMessage>> loaded = await repository.messages(
      report.id,
    );
    expect(loaded.isSuccess, isTrue);
    expect(loaded.data, isNotEmpty);
    expect(loaded.data!.last.senderName, isNotNull);
    print('messages: OK ${loaded.data!.length} pesan');

    // 5. guru klaim & balas
    await client.auth.signInWithPassword(
      email: 'guru.andi@sma-1.sch.id',
      password: password,
    );
    final ReportResult<ReportMessage> reply = await repository.replyAndClaim(
      reportId: report.id,
      content: 'Halo, terima kasih sudah menghubungi saya.',
      isAnonymous: false,
    );
    expect(
      reply.isSuccess,
      isTrue,
      reason: 'replyAndClaim gagal: ${reply.errorMessage}',
    );
    expect(reply.data!.isFromTeacher, isTrue);
    expect(reply.data!.senderName, isNotNull);
    print('replyAndClaim: OK pengirim=${reply.data!.displaySenderName}');

    // 6. guru kedua harus gagal klaim (perlombaan)
    await client.auth.signInWithPassword(
      email: 'guru.siti@sma-1.sch.id',
      password: password,
    );
    final ReportResult<ReportMessage> reply2 = await repository.replyAndClaim(
      reportId: report.id,
      content: 'Saya juga bisa membantu.',
      isAnonymous: false,
    );
    expect(reply2.isSuccess, isFalse);
    print('replyAndClaim guru2 ditolak: ${reply2.errorMessage}');

    // 7. guru kedua tidak boleh melihat thread
    final ReportResult<List<ReportMessage>> blocked =
        await repository.messages(report.id);
    expect(blocked.isSuccess, isTrue);
    expect(blocked.data, isEmpty, reason: 'guru kedua seharusnya diblokir RLS');
    print('RLS guru kedua: OK (0 baris)');

    // 8. cleanup: kembali ke akun siswa (pemilik laporan) lalu hapus
    await client.auth.signInWithPassword(
      email: 'siswa.budi@sma-1.sch.id',
      password: password,
    );
    await client.from('reports').delete().eq('id', report.id);
    // Catatan: RLS hanya mengizinkan siswa menghapus laporan yang masih
    // 'open'. Laporan yang sudah diklaim guru harus dibersihkan oleh
    // admin/service-role, jadi test ini hanya mencatat sisanya.
    final List<Map<String, dynamic>> left = await client
        .from('reports_masked')
        .select('id')
        .eq('id', report.id);
    if (left.isEmpty) {
      print('cleanup: OK');
    } else {
      // Laporan yang sudah diklaim guru hanya bisa dihapus oleh service role,
      // jadi catat id-nya untuk dibersihkan manual.
      print("cleanup: PERLU DIBERSIHKAN admin id=${report.id}");
    }
  }, timeout: const Timeout(Duration(minutes: 3)));
}







