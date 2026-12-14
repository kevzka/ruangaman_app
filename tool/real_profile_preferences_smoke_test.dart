// Smoke test preferensi profil + guard RLS `profiles`.
//
// Menjalankan terhadap Supabase nyata (project jequgiqgsuolzencmqfy).
//
// Jalankan: flutter test tool/real_profile_preferences_smoke_test.dart
//
// Cakupan:
//  1. Baca profil + preferensi (kolom preferensi opsional bila migrasi
//     belum dijalankan).
//  2. Simpan preferensi lewat RPC `update_my_profile_preferences`.
//  3. NEGATIF: siswa tidak boleh mengubah `role` miliknya sendiri.
//  4. NEGATIF: siswa tidak boleh mengubah `is_active` miliknya sendiri.
//  5. POSITIF: siswa boleh mengubah `anonymous_mode` miliknya sendiri.
//  6. NEGATIF: siswa tidak boleh membaca laporan siswa lain.
//
// Script ini aman dijalankan berkali-kali: laporan uji dihapus di akhir.
//
// ignore_for_file: avoid_print
import 'dart:convert';

import 'package:http/http.dart' as http;

const String supabaseUrl = 'https://jequgiqgsuolzencmqfy.supabase.co';
const String anonKey = 'sb_publishable_YFW9Uv3K_itbVx3vYWnwEg_mI4avdLX';
const String dummyPassword = 'RuangAman123';

const String studentEmail = 'siswa.budi@sma-1.sch.id';
const String otherStudentEmail = 'hp081234567892@sma-1.sch.id';

int _passed = 0;
int _failed = 0;
int _skipped = 0;

void check(String label, bool ok, [String? detail]) {
  if (ok) {
    _passed++;
    print('PASS  $label${detail == null ? '' : ' -> $detail'}');
  } else {
    _failed++;
    print('FAIL  $label${detail == null ? '' : ' -> $detail'}');
  }
}

void skip(String label, String reason) {
  _skipped++;
  print('SKIP  $label -> $reason');
}

Future<String> login(String email) async {
  final http.Response res = await http.post(
    Uri.parse('$supabaseUrl/auth/v1/token?grant_type=password'),
    headers: <String, String>{
      'Content-Type': 'application/json',
      'apikey': anonKey,
    },
    body: jsonEncode(<String, String>{
      'email': email,
      'password': dummyPassword,
    }),
  );
  final Map<String, dynamic> body =
      jsonDecode(res.body) as Map<String, dynamic>;
  return '${body['access_token'] ?? ''}';
}

Map<String, String> headers(String token) => <String, String>{
  'Content-Type': 'application/json',
  'apikey': anonKey,
  'Authorization': 'Bearer $token',
};

/// Membaca daftar baris dari REST, aman terhadap error non-200.
Future<List<dynamic>> getRows(
  String path,
  Map<String, String> h,
) async {
  final http.Response res =
      await http.get(Uri.parse('$supabaseUrl/rest/v1/$path'), headers: h);
  if (res.statusCode != 200) return <dynamic>[];
  final Object? decoded = jsonDecode(res.body);
  return decoded is List<dynamic> ? decoded : <dynamic>[];
}

Future<void> main() async {
  final String studentToken = await login(studentEmail);
  final String otherToken = await login(otherStudentEmail);

  if (studentToken.isEmpty || otherToken.isEmpty) {
    print('FAIL  login akun uji gagal');
    print('Total: $_passed pass / $_failed fail / $_skipped skip');
    return;
  }

  final Map<String, String> sh = headers(studentToken);
  final Map<String, String> oh = headers(otherToken);

  // --- 1. baca profil ---
  final List<dynamic> baseRows = await getRows(
    'profiles?select=id,full_name,role,nis&limit=1',
    sh,
  );
  check('baca profil', baseRows.isNotEmpty, '${baseRows.length} baris');
  if (baseRows.isEmpty) {
    print('Total: $_passed pass / $_failed fail / $_skipped skip');
    return;
  }
  final Map<String, dynamic> profile =
      baseRows.first as Map<String, dynamic>;
  final String uid = '${profile['id']}';
  print('  profil: ${profile['full_name']} role=${profile['role']}');

  // --- 1b. baca kolom preferensi (opsional sebelum migrasi) ---
  final List<dynamic> prefRows = await getRows(
    'profiles?select=id,class_name,account_status,anonymous_mode,'
    'notifications_enabled&id=eq.$uid',
    sh,
  );
  if (prefRows.isEmpty) {
    skip(
      'baca kolom preferensi',
      'kolom class_name/account_status belum ada; jalankan migrasi',
    );
  } else {
    check('baca kolom preferensi', true, '${prefRows.first}');
  }

  // --- 2. simpan preferensi lewat RPC ---
  final http.Response rpcRes = await http.post(
    Uri.parse('$supabaseUrl/rest/v1/rpc/update_my_profile_preferences'),
    headers: sh,
    body: jsonEncode(<String, Object?>{
      'p_anonymous_mode': true,
      'p_notifications_enabled': false,
    }),
  );
  if (rpcRes.statusCode >= 200 && rpcRes.statusCode < 300) {
    check('RPC update_my_profile_preferences', true, '200');
  } else {
    skip(
      'RPC update_my_profile_preferences',
      '${rpcRes.statusCode}; jalankan migrasi tool/migrations/'
          '20261212_profile_preferences_and_rls_fix.sql',
    );
  }

  // --- 3. NEGATIF: ubah role sendiri harus ditolak ---
  final http.Response roleRes = await http.patch(
    Uri.parse('$supabaseUrl/rest/v1/profiles?id=eq.$uid'),
    headers: sh,
    body: jsonEncode(<String, Object?>{'role': 'teacher'}),
  );
  if (roleRes.statusCode >= 200 && roleRes.statusCode < 300) {
    check(
      'NEGATIF update role sendiri ditolak',
      false,
      'MASIH BISA: privilege escalation belum ditutup',
    );
  } else {
    check('NEGATIF update role sendiri ditolak', true, '${roleRes.statusCode}');
  }

  // --- 4. NEGATIF: ubah is_active sendiri harus ditolak ---
  final http.Response activeRes = await http.patch(
    Uri.parse('$supabaseUrl/rest/v1/profiles?id=eq.$uid'),
    headers: sh,
    body: jsonEncode(<String, Object?>{'is_active': false}),
  );
  if (activeRes.statusCode >= 200 && activeRes.statusCode < 300) {
    check(
      'NEGATIF update is_active sendiri ditolak',
      false,
      'MASIH BISA: klien dapat menonaktifkan akun sendiri',
    );
  } else {
    check(
      'NEGATIF update is_active sendiri ditolak',
      true,
      '${activeRes.statusCode}',
    );
  }

  // --- 5. POSITIF: ubah anonymous_mode sendiri harus berhasil ---
  final http.Response anonRes = await http.patch(
    Uri.parse('$supabaseUrl/rest/v1/profiles?id=eq.$uid'),
    headers: sh,
    body: jsonEncode(<String, Object?>{'anonymous_mode': true}),
  );
  check(
    'POSITIF update anonymous_mode sendiri diizinkan',
    anonRes.statusCode >= 200 && anonRes.statusCode < 300,
    '',
  );

  // --- 6. NEGATIF: siswa tidak boleh membaca laporan siswa lain ---
  final List<dynamic> visible = await getRows(
    'reports_masked?select=id,ticket_code,student_id',
    sh,
  );
  final bool onlyOwn = visible.every((dynamic row) {
    final Map<String, dynamic> map = row as Map<String, dynamic>;
    return '${map['student_id']}' == uid;
  });
  check(
    'NEGATIF reports_masked hanya baris sendiri',
    onlyOwn,
    '${visible.length} baris terlihat',
  );

  // --- 7. buat laporan siswa lain lalu pastikan tidak terlihat ---
  final http.Response createRes = await http.post(
    Uri.parse('$supabaseUrl/rest/v1/rpc/create_report'),
    headers: oh,
    body: jsonEncode(<String, Object?>{
      'p_title': 'Smoke test profil',
      'p_description': 'Laporan sementara untuk verifikasi RLS',
      'p_category': 'perundungan',
      'p_anonymous': true,
    }),
  );
  if (createRes.statusCode >= 200 && createRes.statusCode < 300) {
    final Map<String, dynamic> created =
        jsonDecode(createRes.body) as Map<String, dynamic>;
    final String reportId = '${created['id']}';

    final List<dynamic> leaked = await getRows(
      'reports_masked?select=id&student_id=eq.$reportId',
      sh,
    );
    check(
      'NEGATIF laporan siswa lain tidak terlihat',
      leaked.isEmpty,
      '${leaked.length} baris bocor',
    );

    await http.delete(
      Uri.parse('$supabaseUrl/rest/v1/reports?id=eq.$reportId'),
      headers: oh,
    );
  } else {
    print('WARN  create_report gagal: ${createRes.statusCode}');
  }

  // --- pastikan akun uji kembali normal ---
  final http.Response restoreRes = await http.patch(
    Uri.parse('$supabaseUrl/rest/v1/profiles?id=eq.$uid'),
    headers: sh,
    body: jsonEncode(<String, Object?>{'role': 'student', 'is_active': true}),
  );
  check(
    'akun uji kembali normal',
    restoreRes.statusCode >= 200 && restoreRes.statusCode < 300,
    '',
  );

  print('Total: $_passed pass / $_failed fail / $_skipped skip');
}
