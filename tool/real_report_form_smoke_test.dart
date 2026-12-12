// Smoke test formulir laporan S2 ke Supabase nyata.
//
// Menguji alur yang dipakai UI:
//  1. login siswa
//  2. createReport() dengan kategori hasil pilihan Langkah 1 S2
//  3. findByTicketCode() -> kode tiket dari server
//  4. cleanup
//
// Jalankan: flutter test tool/real_report_form_smoke_test.dart
//
// ignore_for_file: avoid_print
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
  test('Formulir laporan S2 ke Supabase nyata', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Supabase.initialize(url: supabaseUrl, publishableKey: anonKey);

    final SupabaseClient client = Supabase.instance.client;
    await client.auth.signInWithPassword(
      email: 'siswa.budi@sma-1.sch.id',
      password: password,
    );

    final SupabaseReportRepository repository = SupabaseReportRepository();

    // Semua kategori yang bisa dipilih di Langkah 1 S2.
    const List<ReportCategory> categories = <ReportCategory>[
      ReportCategory.kekerasanFisik,
      ReportCategory.kekerasanVerbal,
      ReportCategory.perundungan,
      ReportCategory.cyberbullying,
      ReportCategory.lainnya,
    ];

    String? createdTicket;
    for (final ReportCategory category in categories) {
      final ReportResult<Report> result = await repository.createReport(
        title: 'Uji formulir S2 ${category.value}',
        description: 'Kronologi uji\n\n---\nLokasi: Kelas - Kelas 9B\n'
            'Waktu: 12 Nov 2025, 09:15\nBukti: Tidak dilampirkan',
        category: category,
        isAnonymous: true,
      );
      if (result.isSuccess) {
        print('createReport(${category.value}): OK '
            '${result.data!.ticketCode} anon=${result.data!.isStudentAnonymous}');
        createdTicket ??= result.data!.ticketCode;
      } else {
        print('createReport(${category.value}): GAGAL ${result.errorMessage}');
      }
    }

    expect(createdTicket, isNotNull, reason: 'tidak ada kategori yang berhasil');

    final ReportResult<Report> found = await repository.findByTicketCode(
      createdTicket!,
    );
    print('findByTicketCode: ${found.isSuccess ? 'OK' : found.errorMessage}');
    expect(found.isSuccess, isTrue);

    // cleanup
    final List<Map<String, dynamic>> rows = await client
        .from('reports')
        .select('id')
        .like('title', 'Uji formulir S2%');
    for (final Map<String, dynamic> row in rows) {
      await client
          .from('report_messages')
          .delete()
          .eq('report_id', '${row['id']}');
      await client.from('reports').delete().eq('id', '${row['id']}');
    }
    print('cleanup: OK (${rows.length} baris dihapus)');
  });
}
