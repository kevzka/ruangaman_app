import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/domain/user_role.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/auth/presentation/pages/role_selection_page.dart';
import '../../features/auth/presentation/state/auth_controller.dart';
import '../../features/student/presentation/pages/student_chat_entry_page.dart';
import '../../features/student/presentation/pages/student_chat_list_page.dart';
import '../../features/student/presentation/pages/student_chat_room_page.dart';
import '../../features/student/presentation/pages/student_home_page.dart';
import '../../features/student/presentation/pages/student_profile_page.dart';
import '../../features/student/presentation/pages/student_report_form_page.dart';
import '../../features/student/presentation/pages/student_report_list_page.dart';
import '../../features/student/presentation/pages/student_report_sent_page.dart';
import '../../features/student/presentation/pages/student_ticket_status_page.dart';
import '../../features/teacher/presentation/pages/teacher_chat_room_page.dart';
import '../../features/teacher/presentation/pages/teacher_home_page.dart';
import '../../features/teacher/presentation/pages/teacher_message_list_page.dart';
import '../../features/teacher/presentation/pages/teacher_profile_info_page.dart';
import '../../features/teacher/presentation/pages/teacher_profile_page.dart';
import '../../features/teacher/presentation/pages/teacher_report_detail_page.dart';
import '../../features/teacher/presentation/pages/teacher_report_list_page.dart';
import 'app_routes.dart';

export 'app_routes.dart';

/// Halaman tujuan sesuai peran akun yang sedang login.
String homeRouteFor(UserRole? role) =>
    role == UserRole.teacher ? AppRoutes.teacher : AppRoutes.student;

/// Membangun router dengan guard berbasis status autentikasi.
GoRouter buildAppRouter(AuthController controller) {
  return GoRouter(
    initialLocation: AppRoutes.role,
    refreshListenable: controller,
    redirect: (BuildContext context, GoRouterState state) {
      final bool loggedIn = controller.isAuthenticated;
      final String location = state.matchedLocation;

      final bool atRole = location == AppRoutes.role;
      final bool atLogin = location.startsWith(AppRoutes.login);
      final bool atRegister = location.startsWith(AppRoutes.register);
      final bool atStudent = location.startsWith(AppRoutes.student);
      final bool atTeacher = location.startsWith(AppRoutes.teacher);

      if (!loggedIn && (atStudent || atTeacher)) {
        return AppRoutes.role;
      }
      if (loggedIn && (atRole || atLogin || atRegister)) {
        return homeRouteFor(controller.account?.role);
      }
      return null;
    },
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.role,
        builder: (BuildContext context, GoRouterState state) =>
            const RoleSelectionPage(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (BuildContext context, GoRouterState state) {
          final String? role = state.uri.queryParameters['role'];
          return LoginPage(role: UserRole.fromValue(role));
        },
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (BuildContext context, GoRouterState state) {
          final String? role = state.uri.queryParameters['role'];
          return RegisterPage(role: UserRole.fromValue(role));
        },
      ),
      GoRoute(
        path: AppRoutes.student,
        builder: (BuildContext context, GoRouterState state) {
          final account = controller.account;
          return StudentHomePage(
            name: account?.fullName,
            phone: account?.phone,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.studentChat,
        builder: (BuildContext context, GoRouterState state) =>
            const StudentChatEntryPage(),
      ),
      GoRoute(
        path: AppRoutes.studentChatList,
        builder: (BuildContext context, GoRouterState state) =>
            const StudentChatListPage(),
      ),
      GoRoute(
        path: AppRoutes.studentChatRoom,
        builder: (BuildContext context, GoRouterState state) {
          final String? code = state.uri.queryParameters['kode'];
          final String? reportId = state.uri.queryParameters['id'];
          final bool isNew = state.uri.queryParameters['baru'] == '1';
          return StudentChatRoomPage(
            ticketCode: code ?? 'RA-7K4Q-92XM',
            reportId: reportId,
            isNewChat: isNew,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.studentReportForm,
        builder: (BuildContext context, GoRouterState state) =>
            const StudentReportFormPage(),
      ),
      GoRoute(
        path: AppRoutes.studentReportList,
        builder: (BuildContext context, GoRouterState state) =>
            const StudentReportListPage(),
      ),
      GoRoute(
        path: AppRoutes.studentReportSent,
        builder: (BuildContext context, GoRouterState state) {
          final String? code = state.uri.queryParameters['kode'];
          return StudentReportSentPage(ticketCode: code ?? 'RA-7K4Q-92XM');
        },
      ),
      GoRoute(
        path: AppRoutes.studentTicketStatus,
        builder: (BuildContext context, GoRouterState state) =>
            StudentTicketStatusPage(
              initialTicketCode: state.uri.queryParameters['kode'],
            ),
      ),
      GoRoute(
        path: AppRoutes.studentProfile,
        builder: (BuildContext context, GoRouterState state) =>
            const StudentProfilePage(),
      ),
      GoRoute(
        path: AppRoutes.teacher,
        builder: (BuildContext context, GoRouterState state) {
          final account = controller.account;
          return TeacherHomePage(
            name: account?.fullName,
            phone: account?.phone,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.teacherMessages,
        builder: (BuildContext context, GoRouterState state) =>
            const TeacherMessageListPage(),
      ),
      GoRoute(
        path: AppRoutes.teacherChatRoom,
        builder: (BuildContext context, GoRouterState state) {
          final String? code = state.uri.queryParameters['kode'];
          return TeacherChatRoomPage(ticketCode: code ?? 'RA-7K4Q-92XM');
        },
      ),
      GoRoute(
        path: AppRoutes.teacherReportList,
        builder: (BuildContext context, GoRouterState state) =>
            const TeacherReportListPage(),
      ),
      GoRoute(
        path: AppRoutes.teacherReportDetail,
        builder: (BuildContext context, GoRouterState state) {
          final String? code = state.uri.queryParameters['kode'];
          return TeacherReportDetailPage(ticketCode: code ?? 'RA-7K4Q-92XM');
        },
      ),
      GoRoute(
        path: AppRoutes.teacherProfile,
        builder: (BuildContext context, GoRouterState state) =>
            const TeacherProfilePage(),
      ),
      GoRoute(
        path: AppRoutes.teacherProfileNotifications,
        builder: (BuildContext context, GoRouterState state) =>
            const TeacherProfileInfoPage(
              title: 'Notifikasi laporan',
              description:
                  'Anda menerima notifikasi saat ada laporan baru yang perlu '
                  'ditindaklanjuti.',
            ),
      ),
      GoRoute(
        path: AppRoutes.teacherProfileSecurity,
        builder: (BuildContext context, GoRouterState state) =>
            const TeacherProfileInfoPage(
              title: 'Keamanan akun',
              description:
                  'Ganti kata sandi dan kelola perangkat yang terhubung ke '
                  'akun Anda.',
            ),
      ),
      GoRoute(
        path: AppRoutes.teacherProfileHelp,
        builder: (BuildContext context, GoRouterState state) =>
            const TeacherProfileInfoPage(
              title: 'Bantuan & panduan',
              description:
                  'Pelajari cara menggunakan RuangAman dan alur penanganan '
                  'laporan.',
            ),
      ),
    ],
  );
}
