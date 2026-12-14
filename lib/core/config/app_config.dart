/// Konfigurasi aplikasi terpusat.
///
/// Seluruh path asset (logo, ilustrasi, dll) serta kredensial Supabase
/// dideklarasikan di sini agar mudah diganti tanpa menyentuh widget maupun
/// halaman.
///
/// Nilai kredensial dapat dioverride saat build/run melalui `--dart-define`:
///
/// ```sh
/// flutter run --dart-define=SUPABASE_URL=https://xxx.supabase.co \
///             --dart-define=SUPABASE_ANON_KEY=sb_publishable_xxx
/// ```
class AppConfig {
  const AppConfig._();

  /// Path asset logo aplikasi (RuangAman).
  ///
  /// File: `assets/images/logo_ruangaman.png`
  static const String logoPath = 'assets/images/logo_ruangaman.png';

  /// Nama aplikasi yang ditampilkan di UI.
  static const String appName = 'RuangAman';

  /// Nama executable / label aplikasi.
  static const String appTitle = 'antiBully app';

  /// Nama peran siswa.
  static const String studentLabel = 'Siswa';

  /// Nama peran guru.
  static const String teacherLabel = 'Guru';

  /// Jabatan yang ditampilkan pada halaman profil guru.
  ///
  /// Sumber: Figma `antiBully` -> `14 Prototype Guru BK` -> frame `G7`.
  /// Terminologi produk memakai "guru", jadi nilai default hanya "Guru"
  /// (bukan singkatan/iringan "BK"). Bisa dioverride saat build/run:
  /// `--dart-define=TEACHER_JOB_TITLE=...`.
  static const String teacherJobTitle = String.fromEnvironment(
    'TEACHER_JOB_TITLE',
    defaultValue: 'Guru',
  );

  /// Nama sekolah yang ditampilkan pada halaman profil guru.
  ///
  /// Sumber: Figma `antiBully` -> `14 Prototype Guru BK` -> frame `G7`.
  /// Bisa dioverride saat build/run:
  /// `--dart-define=SCHOOL_NAME=...`.
  static const String defaultSchoolName = String.fromEnvironment(
    'SCHOOL_NAME',
    defaultValue: 'SMP Nusantara 01',
  );

  /// URL Supabase project.
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://jequgiqgsuolzencmqfy.supabase.co',
  );

  /// Publishable (anon) key Supabase. Aman untuk dipakai di sisi client.
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_YFW9Uv3K_itbVx3vYWnwEg_mI4avdLX',
  );

  /// Edge Function untuk pendaftaran akun (nomor HP -> email sintetis).
  static const String registerFunctionUrl = String.fromEnvironment(
    'SUPABASE_REGISTER_FUNCTION',
    defaultValue:
        'https://jequgiqgsuolzencmqfy.supabase.co/functions/v1/register-user',
  );

  /// Domain sekolah yang dipakai untuk membentuk email sintetis dari nomor HP.
  static const String schoolDomain = 'sma-1.sch.id';

  /// Mengubah nomor HP menjadi email sintetis yang sah untuk Supabase Auth.
  ///
  /// Contoh: `08123456789` -> `hp08123456789@sma-1.sch.id`.
  static String syntheticEmailFromPhone(String phone) {
    final String digits = phone.replaceAll(RegExp(r'\D'), '');
    return 'hp$digits@$schoolDomain';
  }
}
