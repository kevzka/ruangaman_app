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

  /// Konfirmasi laporan terkirim (S3) dengan kode tiket.
  static const String studentReportSent = '/student/report/sent';

  static const String teacherMessages = '/teacher/messages';
  static const String teacherChatRoom = '/teacher/chat/room';
}
