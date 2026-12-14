/// Path routing aplikasi.
///
/// Dipisah dari `app_router.dart` supaya widget bersama di `lib/shared/`
/// bisa memakai konstanta route tanpa mengimpor halaman fitur (menghindari
/// ketergantungan siklik).
class AppRoutes {
  const AppRoutes._();

  static const String role = '/role';
  static const String login = '/login';
  static const String register = '/register';
  static const String student = '/student';
  static const String teacher = '/teacher';
  static const String studentChat = '/student/chat';
  static const String studentChatList = '/student/chats';
  static const String studentChatRoom = '/student/chat/room';

  /// Formulir pelaporan siswa (S2, 3 langkah).
  static const String studentReportForm = '/student/report/form';

  /// Daftar laporan siswa ("Laporan Saya").
  static const String studentReportList = '/student/reports';

  /// Konfirmasi laporan terkirim (S3) dengan kode tiket.
  static const String studentReportSent = '/student/report/sent';

  /// Halaman cek status tiket siswa (S4).
  static const String studentTicketStatus = '/student/report/status';

  /// Halaman profil siswa.
  static const String studentProfile = '/student/profile';

  static const String teacherMessages = '/teacher/messages';
  static const String teacherChatRoom = '/teacher/chat/room';

  /// Daftar laporan guru ("Laporan", G3).
  static const String teacherReportList = '/teacher/reports';

  /// Halaman detail laporan guru (G4).
  static const String teacherReportDetail = '/teacher/report/detail';

  /// Halaman profil guru (G7).
  static const String teacherProfile = '/teacher/profile';

  /// Sub-halaman profil guru: notifikasi laporan.
  static const String teacherProfileNotifications = '/teacher/profile/notifikasi';

  /// Sub-halaman profil guru: keamanan akun.
  static const String teacherProfileSecurity = '/teacher/profile/keamanan';

  /// Sub-halaman profil guru: bantuan & panduan.
  static const String teacherProfileHelp = '/teacher/profile/bantuan';
}
