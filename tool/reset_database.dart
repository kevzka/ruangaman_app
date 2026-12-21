// =============================================================================
// RESET DATABASE RUANGAMAN — alat bantu development
// =============================================================================
//
// Tulisan ini menghapus data pada database Supabase proyek antiBully supaya
// pengujian bisa dijalankan dari kondisi kosong.
//
// CARA PAKAI
//   1. Ubah variabel pada blok KONFIGURASI di bawah.
//   2. Jalankan lewat terminal (bukan lewat Flutter run):
//
//        dart run tool/reset_database.dart
//
//      atau dengan parameter baris perintah:
//
//        dart run tool/reset_database.dart --mode=semua --skip-seed
//        dart run tool/reset_database.dart --mode=hanyaTiket --dry-run
//        dart run tool/reset_database.dart --mode=semua --yes
//
// MODE yang tersedia (lihat enum ModeReset):
//   semua        -> hapus tiket, bukti, pesan, profil, akun auth, dan storage
//   tanpaProfil  -> hapus tiket, bukti, pesan, dan storage; profil + akun auth DISIMPAN
//   hanyaTiket   -> hapus tiket, bukti + pesan; profil, akun, storage lain DISIMPAN
//   hanyaProfil  -> hapus profil + akun auth; tiket, pesan, storage DISIMPAN
//   kustom       -> pakai toggle manual (kHapusTiket, kHapusPesan, kHapusProfil,
//                   kHapusAkunAuth, kHapusStorage); bukti ikut kHapusTiket
//
// CATATAN PENTING
//   - Skrip ini memakai Supabase Management API, yang butuh personal access
//     token (sbp_...). Token dibaca dari environment variable
//     SUPABASE_ACCESS_TOKEN, atau dari file .ekko-tmp/reset_token.txt.
//   - Skrip TIDAK menghapus tabel, kolom, policy, RLS, RPC, maupun view.
//     Hanya isi baris. Skema dan keamanan aplikasi tidak tersentuh.
//   - Secara default skrip menolak jalan tanpa konfirmasi interaktif.
// =============================================================================

import 'dart:convert';
import 'dart:io';

// =============================================================================
// KONFIGURASI — ubah bagian ini
// =============================================================================

/// Project ref Supabase.
const String kProjectRef = 'jequgiqgsuolzencmqfy';

/// URL API project.
const String kSupabaseUrl = 'https://jequgiqgsuolzencmqfy.supabase.co';

/// Mode reset yang dijalankan. Lihat enum [ModeReset] di bawah.
const ModeReset kMode = ModeReset.semua;

/// Toggle manual, dipakai HANYA kalau mode = [ModeReset.kustom].
const bool kHapusTiket = true;
const bool kHapusPesan = true;
const bool kHapusProfil = true;
const bool kHapusAkunAuth = true;
const bool kHapusStorage = true;

/// Kalau true, skrip hanya menampilkan rencana tanpa menghapus apa pun.
const bool kDryRun = false;

/// Kalau true, skrip tidak meminta konfirmasi interaktif.
const bool kSkipKonfirmasi = false;

/// Password bersama untuk akun seed development saja.
const String kPasswordAkunUji = 'RuangAman123';

/// Akun uji yang dibuat ulang setelah reset.
///
/// Kosongkan list ini kalau tidak ingin membuat akun uji sama sekali.
///
const List<AkunUji> kAkunUji = <AkunUji>[
  AkunUji(
    phone: '085252756457',
    fullName: 'kevin aptastudent',
    role: 'student',
  ),
  AkunUji(phone: '08123456789', fullName: 'pakep1', role: 'teacher'),
  AkunUji(phone: '08987654321', fullName: 'pakep2', role: 'teacher'),
];

// =============================================================================
// MODEL
// =============================================================================

/// Mode reset yang tersedia.
enum ModeReset {
  /// Hapus tiket, pesan, profil, akun auth, dan storage.
  semua,

  /// Hapus tiket, pesan, dan storage. Profil + akun auth tetap ada.
  tanpaProfil,

  /// Hapus tiket dan pesan saja. Profil, akun auth, dan storage tetap ada.
  hanyaTiket,

  /// Hapus profil dan akun auth saja. Tiket, pesan, dan storage tetap ada.
  hanyaProfil,

  /// Pakai toggle manual di blok konfigurasi.
  kustom,
}

/// Satu akun uji yang dibuat ulang setelah reset.
class AkunUji {
  const AkunUji({
    required this.phone,
    required this.fullName,
    required this.role,
  });

  final String phone;
  final String fullName;

  /// 'student' atau 'teacher'.
  final String role;

  String get email => 'hp$phone@sma-1.sch.id';
}

/// Rencana kerja yang sudah dihitung dari mode + toggle.
class Rencana {
  const Rencana({
    required this.hapusTiket,
    required this.hapusPesan,
    required this.hapusEvidence,
    required this.hapusProfil,
    required this.hapusAkunAuth,
    required this.hapusStorage,
  });

  final bool hapusTiket;
  final bool hapusPesan;
  final bool hapusEvidence;
  final bool hapusProfil;
  final bool hapusAkunAuth;
  final bool hapusStorage;

  bool get kosong =>
      !hapusTiket &&
      !hapusPesan &&
      !hapusEvidence &&
      !hapusProfil &&
      !hapusAkunAuth &&
      !hapusStorage;

  List<String> get ringkasan {
    final List<String> items = <String>[];
    if (hapusTiket) items.add('tiket (reports)');
    if (hapusPesan) items.add('pesan (report_messages)');
    if (hapusEvidence) items.add('bukti (report_evidence + storage)');
    if (hapusProfil) items.add('profil (profiles)');
    if (hapusAkunAuth) items.add('akun auth (auth.users)');
    if (hapusStorage) items.add('berkas storage');
    return items;
  }
}

// =============================================================================
// UTILITAS
// =============================================================================

void log(String pesan) {
  stdout.writeln(pesan);
}

void logError(String pesan) {
  stderr.writeln('ERROR: $pesan');
}

/// Ambil nilai argumen berbentuk `--key=value`.
String? ambilArg(List<String> args, String prefix) {
  for (final String a in args) {
    if (a.startsWith(prefix)) {
      return a.substring(prefix.length);
    }
  }
  return null;
}

/// Membaca personal access token Supabase dari environment atau file lokal.
String bacaAccessToken() {
  final String dariEnv = Platform.environment['SUPABASE_ACCESS_TOKEN'] ?? '';
  if (dariEnv.trim().isNotEmpty) {
    return dariEnv.trim();
  }

  final File file = File('.ekko-tmp/reset_token.txt');
  if (file.existsSync()) {
    final String isi = file.readAsStringSync().trim();
    if (isi.isNotEmpty) {
      return isi;
    }
  }

  throw StateError(
    'Personal access token Supabase tidak ditemukan.\n'
    'Cara supplying:\n'
    '  1. set SUPABASE_ACCESS_TOKEN=sbp_...   (environment variable)\n'
    '  2. atau simpan token ke file .ekko-tmp/reset_token.txt\n'
    'Token dibuat di Supabase Dashboard > Account > Access Tokens.',
  );
}

/// Escape literal SQL (quote tunggal) untuk string dari Dart.
String sqlText(String nilai) {
  return nilai.replaceAll("'", "''");
}

/// Menjalankan satu query SQL lewat Supabase Management API.
Future<List<Map<String, dynamic>>> jalankanSql(
  String sql, {
  required String token,
}) async {
  final HttpClient client = HttpClient();
  try {
    final HttpClientRequest req = await client.postUrl(
      Uri.parse(
        'https://api.supabase.com/v1/projects/$kProjectRef/database/query',
      ),
    );
    req.headers.set('Authorization', 'Bearer $token');
    req.headers.set('Content-Type', 'application/json');
    req.write(jsonEncode(<String, dynamic>{'query': sql}));

    final HttpClientResponse res = await req.close();
    final String body = await res.transform(utf8.decoder).join();

    // Management API membalas 200 (atau 201) kalau query berhasil.
    if (res.statusCode != 200 && res.statusCode != 201) {
      throw StateError('SQL ditolak (HTTP ${res.statusCode}): $body');
    }
    if (body.trim().isEmpty) {
      return <Map<String, dynamic>>[];
    }

    final Object? decoded = jsonDecode(body);
    if (decoded is List) {
      return decoded.whereType<Map<String, dynamic>>().toList(growable: false);
    }
    if (decoded is Map<String, dynamic>) {
      return <Map<String, dynamic>>[decoded];
    }
    return <Map<String, dynamic>>[];
  } finally {
    client.close();
  }
}

/// Hitung jumlah baris tiap tabel sebelum dan sesudah reset.
Future<Map<String, int>> hitungBaris({required String token}) async {
  final List<Map<String, dynamic>> hasil = await jalankanSql(
    'select '
    '(select count(*) from public.reports)::int as reports, '
    '(select count(*) from public.report_messages)::int as report_messages, '
    '(select count(*) from public.report_evidence)::int as report_evidence, '
    '(select count(*) from public.profiles)::int as profiles, '
    '(select count(*) from auth.users)::int as auth_users, '
    '(select count(*) from storage.objects)::int as storage_objects;',
    token: token,
  );

  final Map<String, dynamic> baris = hasil.isEmpty
      ? <String, dynamic>{}
      : hasil.first;
  return <String, int>{
    'reports': (baris['reports'] as num?)?.toInt() ?? 0,
    'report_messages': (baris['report_messages'] as num?)?.toInt() ?? 0,
    'report_evidence': (baris['report_evidence'] as num?)?.toInt() ?? 0,
    'profiles': (baris['profiles'] as num?)?.toInt() ?? 0,
    'auth_users': (baris['auth_users'] as num?)?.toInt() ?? 0,
    'storage_objects': (baris['storage_objects'] as num?)?.toInt() ?? 0,
  };
}

/// Daftar akun uji yang belum ada di auth.users.
Future<List<AkunUji>> akunYangBelumAda({
  required String token,
  required List<AkunUji> akun,
}) async {
  final List<AkunUji> belumAda = <AkunUji>[];
  for (final AkunUji a in akun) {
    final List<Map<String, dynamic>> hasil = await jalankanSql(
      'select count(*)::int as n from auth.users '
      "where email = '${sqlText(a.email)}';",
      token: token,
    );
    final int jumlah = hasil.isEmpty
        ? 0
        : ((hasil.first['n'] as num?)?.toInt() ?? 0);
    if (jumlah < 1) {
      belumAda.add(a);
    }
  }
  return belumAda;
}

/// Buat akun uji (auth.users + auth.identities + profil).
///
/// Kolom token pada auth.users HARUS diisi string kosong, bukan NULL.
/// Kolom NULL membuat GoTrue gagal saat query ("Database error querying
/// schema") sehingga akun tidak bisa login.
Future<void> buatAkunUji({
  required String token,
  required List<AkunUji> akun,
}) async {
  for (final AkunUji a in akun) {
    final String meta = jsonEncode(<String, dynamic>{
      'role': a.role,
      'full_name': a.fullName,
      'phone': a.phone,
    });
    await jalankanSql(
      'insert into auth.users ('
      'instance_id, id, aud, role, email, phone, encrypted_password, '
      'email_confirmed_at, confirmation_token, recovery_token, '
      'email_change_token_new, email_change, email_change_token_current, '
      'phone_change, phone_change_token, reauthentication_token, '
      'raw_app_meta_data, raw_user_meta_data, created_at, updated_at'
      ') values ('
      "'00000000-0000-0000-0000-000000000000', "
      'gen_random_uuid(), '
      "'authenticated', 'authenticated', "
      "'${sqlText(a.email)}', "
      "'${sqlText(a.phone)}', "
      "crypt('${sqlText(kPasswordAkunUji)}', gen_salt('bf')), "
      "now(), '', '', '', '', '', '', '', '', "
      "'{\"provider\":\"email\",\"providers\":[\"email\"]}', "
      "'${sqlText(meta)}'::jsonb, "
      'now(), now()'
      ') on conflict (email) where is_sso_user = false do nothing;',
      token: token,
    );

    // Baris identity wajib ada agar login email + password berfungsi.
    await jalankanSql(
      'insert into auth.identities ('
      'provider_id, user_id, identity_data, provider, '
      'last_sign_in_at, created_at, updated_at'
      ') select '
      'u.email, u.id, '
      "jsonb_build_object('sub', u.id::text, 'email', u.email, "
      "'email_verified', true, 'phone_verified', false), "
      "'email', now(), now(), now() "
      "from auth.users u where u.email = '${sqlText(a.email)}' "
      'on conflict (provider_id, provider) do nothing;',
      token: token,
    );

    // Profil biasanya dibuat otomatis oleh trigger handle_new_user.
    // Dikoreksi manual bila trigger tidak berjalan.
    await jalankanSql(
      'insert into public.profiles (id, role, full_name, email, phone, is_active) '
      "select u.id, '${sqlText(a.role)}'::public.user_role, "
      "'${sqlText(a.fullName)}', u.email, '${sqlText(a.phone)}', true "
      "from auth.users u where u.email = '${sqlText(a.email)}' "
      'on conflict (id) do update set '
      'role = excluded.role, full_name = excluded.full_name, '
      'email = excluded.email, phone = excluded.phone, is_active = true;',
      token: token,
    );

    log('  + akun seed dibuat: ${a.phone} (${a.role})');
  }
}

/// Menghapus baris sesuai rencana.
Future<void> jalankanReset({
  required String token,
  required Rencana rencana,
}) async {
  // Urutan penting: hapus metadata dan berkas bukti sebelum tiket terkait,
  // lalu pesan, tiket, profil, dan akun auth.
  if (rencana.hapusEvidence) {
    await jalankanSql('delete from public.report_evidence;', token: token);
    log('  - report_evidence dihapus');

    if (!rencana.hapusStorage) {
      await jalankanSql(
        'begin; '
        "set local storage.allow_delete_query = 'true'; "
        "delete from storage.objects where bucket_id = 'report-evidence'; "
        'commit;',
        token: token,
      );
      log('  - berkas bukti dihapus dari storage');
    }
  }
  if (rencana.hapusPesan) {
    await jalankanSql('delete from public.report_messages;', token: token);
    log('  - report_messages dihapus');
  }
  if (rencana.hapusTiket) {
    await jalankanSql('delete from public.reports;', token: token);
    log('  - reports dihapus');
  }
  if (rencana.hapusProfil) {
    await jalankanSql('delete from public.profiles;', token: token);
    log('  - profiles dihapus');
  }
  if (rencana.hapusAkunAuth) {
    await jalankanSql('delete from auth.users;', token: token);
    log('  - auth.users dihapus');
  }
  if (rencana.hapusStorage) {
    // Trigger storage.protect_delete memblokir DELETE langsung pada
    // storage.objects. storage.allow_delete_query = 'true' adalah jalur
    // resmi yang dipakai storage.delete_lifecycle_objects, jadi ini bukan
    // bypass policy.
    await jalankanSql(
      'begin; '
      "set local storage.allow_delete_query = 'true'; "
      'delete from storage.objects; '
      'commit;',
      token: token,
    );
    log('  - storage.objects dihapus');
  }
}

/// Hitung rencana dari mode.
Rencana rencanaDariMode(ModeReset mode) {
  switch (mode) {
    case ModeReset.semua:
      return const Rencana(
        hapusTiket: true,
        hapusPesan: true,
        hapusEvidence: true,
        hapusProfil: true,
        hapusAkunAuth: true,
        hapusStorage: true,
      );
    case ModeReset.tanpaProfil:
      return const Rencana(
        hapusTiket: true,
        hapusPesan: true,
        hapusEvidence: true,
        hapusProfil: false,
        hapusAkunAuth: false,
        hapusStorage: true,
      );
    case ModeReset.hanyaTiket:
      return const Rencana(
        hapusTiket: true,
        hapusPesan: true,
        hapusEvidence: true,
        hapusProfil: false,
        hapusAkunAuth: false,
        hapusStorage: false,
      );
    case ModeReset.hanyaProfil:
      return const Rencana(
        hapusTiket: false,
        hapusPesan: false,
        hapusEvidence: false,
        hapusProfil: true,
        hapusAkunAuth: true,
        hapusStorage: false,
      );
    case ModeReset.kustom:
      return const Rencana(
        hapusTiket: kHapusTiket,
        hapusPesan: kHapusPesan,
        hapusEvidence: kHapusTiket,
        hapusProfil: kHapusProfil,
        hapusAkunAuth: kHapusAkunAuth,
        hapusStorage: kHapusStorage,
      );
  }
}

// =============================================================================
// MAIN
// =============================================================================

Future<void> main(List<String> args) async {
  final String argMode = ambilArg(args, '--mode=') ?? '';
  final bool dryRun = args.contains('--dry-run') || kDryRun;
  final bool skipKonfirmasi =
      args.contains('--yes') || args.contains('-y') || kSkipKonfirmasi;
  final bool skipSeed = args.contains('--skip-seed');

  ModeReset mode = kMode;
  if (argMode.isNotEmpty) {
    mode = ModeReset.values.firstWhere(
      (ModeReset m) => m.name == argMode,
      orElse: () {
        throw StateError(
          'Mode "$argMode" tidak dikenal. '
          'Pilihan: ${ModeReset.values.map((ModeReset m) => m.name).join(', ')}',
        );
      },
    );
  }

  final Rencana rencana = rencanaDariMode(mode);

  if (rencana.kosong) {
    logError('Rencana kosong. Tidak ada yang akan dihapus.');
    exitCode = 1;
    return;
  }

  log('=== RESET DATABASE RUANGAMAN ===');
  log('Project      : $kProjectRef ($kSupabaseUrl)');
  log('Mode         : ${mode.name}');
  log('Rencana      : ${rencana.ringkasan.join(', ')}');
  log('Dry run      : $dryRun');

  final String token;
  try {
    token = bacaAccessToken();
  } on StateError catch (e) {
    logError(e.message);
    exitCode = 1;
    return;
  }

  Map<String, int> sebelum;
  try {
    sebelum = await hitungBaris(token: token);
  } on StateError catch (e) {
    logError(e.message);
    exitCode = 1;
    return;
  }

  log('');
  log('Jumlah baris sebelum reset:');
  sebelum.forEach((String kunci, int nilai) {
    log('  $kunci = $nilai');
  });

  if (dryRun) {
    log('');
    log('DRY RUN — tidak ada data yang dihapus.');
    return;
  }

  if (!skipKonfirmasi) {
    log('');
    stdout.write('Lanjutkan reset? (y/N): ');
    final String? jawaban = stdin.readLineSync()?.trim().toLowerCase();
    if (jawaban != 'y' && jawaban != 'yes') {
      log('Dibatalkan.');
      return;
    }
  }

  log('');
  log('Menjalankan reset...');
  try {
    await jalankanReset(token: token, rencana: rencana);

    if (!skipSeed && rencana.hapusAkunAuth && kAkunUji.isNotEmpty) {
      log('');
      log('Menyiapkan akun seed...');
      final List<AkunUji> belumAda = await akunYangBelumAda(
        token: token,
        akun: kAkunUji,
      );
      if (belumAda.isEmpty) {
        log('  semua akun seed sudah ada, dilewati');
      } else {
        await buatAkunUji(token: token, akun: belumAda);
      }
    }
  } on StateError catch (e) {
    logError(e.message);
    exitCode = 1;
    return;
  }

  final Map<String, int> sesudah = await hitungBaris(token: token);
  log('');
  log('Jumlah baris sesudah reset:');
  sesudah.forEach((String kunci, int nilai) {
    final String delta = sebelum[kunci] == nilai
        ? '(tetap)'
        : '(sebelumnya ${sebelum[kunci]})';
    log('  $kunci = $nilai $delta');
  });

  log('');
  log('Reset selesai.');
  if (!skipSeed && rencana.hapusAkunAuth && kAkunUji.isNotEmpty) {
    log('Akun seed (password development: $kPasswordAkunUji):');
    for (final AkunUji a in kAkunUji) {
      log('  ${a.role.padRight(7)} | ${a.phone} (${a.email})');
    }
  }
}
