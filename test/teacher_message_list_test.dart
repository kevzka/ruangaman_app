import 'package:antibully_app/app/di/report_scope.dart';
import 'package:antibully_app/features/reports/domain/entities/report.dart';
import 'package:antibully_app/features/teacher/presentation/pages/teacher_message_list_page.dart';
import 'package:antibully_app/features/teacher/presentation/state/teacher_message_list_controller.dart';
import 'package:antibully_app/features/teacher/presentation/state/teacher_read_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_report_repository.dart';

Report buildClaimedReport({
  required String id,
  required String ticketCode,
  ReportOrigin origin = ReportOrigin.chat,
}) {
  return Report(
    id: id,
    ticketCode: ticketCode,
    title: 'Laporan $id',
    description: 'Cerita singkat.',
    category: ReportCategory.perundungan,
    isStudentAnonymous: true,
    status: ReportStatus.open,
    isClaimed: true,
    origin: origin,
    createdAt: DateTime.now(),
    studentName: 'Siswa Anonim',
  );
}

void main() {
  setUp(() {
    TeacherReadState.reset();
  });

  testWidgets('menampilkan daftar percakapan dari database', (
    WidgetTester tester,
  ) async {
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[
        buildClaimedReport(id: 'r1', ticketCode: 'RA-0000-0001'),
        buildClaimedReport(id: 'r2', ticketCode: 'RA-0000-0002'),
      ],
      messageList: <ReportMessage>[
        ReportMessage(
          id: 'm1',
          reportId: 'r1',
          content: 'Halo Bu, saya butuh bantuan.',
          senderRole: ReportSenderRole.siswa,
          createdAt: DateTime.now(),
          senderName: 'Siswa Anonim',
        ),
      ],
    );

    await tester.pumpWidget(
      ReportScope(
        repository: repository,
        child: const MaterialApp(home: TeacherMessageListPage()),
      ),
    );
    await tester.pumpAndSettle();

    // Judul header "Pesan" (18px) dan label bottom nav "Pesan" (12px).
    expect(find.text('Pesan'), findsNWidgets(2));
    expect(find.text('RA-0000-0001'), findsOneWidget);
    expect(find.text('RA-0000-0002'), findsOneWidget);
    // Cuplikan pesan terakhir tampil pada tiap baris percakapan.
    expect(
      find.text('Halo Bu, saya butuh bantuan.'),
      findsNWidgets(2),
    );
  });

  testWidgets('header menampilkan jumlah percakapan belum dibaca', (
    WidgetTester tester,
  ) async {
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[
        buildClaimedReport(id: 'r1', ticketCode: 'RA-0000-0001'),
      ],
      messageList: <ReportMessage>[
        ReportMessage(
          id: 'm1',
          reportId: 'r1',
          content: 'Belum dibalas',
          senderRole: ReportSenderRole.siswa,
          createdAt: DateTime.now(),
        ),
      ],
    );

    await tester.pumpWidget(
      ReportScope(
        repository: repository,
        child: const MaterialApp(home: TeacherMessageListPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 percakapan belum dibaca'), findsOneWidget);
    expect(find.textContaining('Tandai semua'), findsOneWidget);
  });

  test('controller menandai percakapan sudah dibaca', () async {
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[
        buildClaimedReport(id: 'r1', ticketCode: 'RA-0000-0001'),
      ],
      messageList: <ReportMessage>[
        ReportMessage(
          id: 'm1',
          reportId: 'r1',
          content: 'Belum dibalas',
          senderRole: ReportSenderRole.siswa,
          createdAt: DateTime.now(),
        ),
      ],
    );

    final TeacherMessageListController controller =
        TeacherMessageListController(repository);
    await controller.start();

    expect(controller.threads.length, 1);
    expect(controller.unreadConversationCount, 1);

    controller.markAsRead('r1');
    expect(controller.unreadConversationCount, 0);
    expect(controller.hasUnread, isFalse);

    controller.dispose();
  });

  test('halaman pesan hanya menampilkan thread dari chat langsung', () async {
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[
        Report(
          id: 'r1',
          ticketCode: 'RA-0000-0001',
          title: 'Laporan terbuka',
          description: '',
          category: ReportCategory.perundungan,
          isStudentAnonymous: true,
          status: ReportStatus.open,
          origin: ReportOrigin.form,
          createdAt: DateTime.now(),
        ),
      ],
    );

    final TeacherMessageListController controller =
        TeacherMessageListController(repository);
    await controller.start();

    expect(controller.threads, isEmpty);

    controller.dispose();
  });

  test('chat langsung yang belum diklaim tetap terlihat guru', () async {
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[
        Report(
          id: 'r1',
          ticketCode: 'RA-0000-0001',
          title: 'Chat baru',
          description: '',
          category: ReportCategory.perundungan,
          isStudentAnonymous: true,
          status: ReportStatus.open,
          origin: ReportOrigin.chat,
          createdAt: DateTime.now(),
        ),
      ],
    );

    final TeacherMessageListController controller =
        TeacherMessageListController(repository);
    await controller.start();

    expect(controller.threads.length, 1);
    expect(controller.threads.first.ticketCode, 'RA-0000-0001');

    controller.dispose();
  });
}
