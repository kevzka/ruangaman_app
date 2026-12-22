import 'package:antibully_app/app/di/report_scope.dart';
import 'package:antibully_app/features/reports/domain/entities/report.dart';
import 'package:antibully_app/features/teacher/presentation/pages/teacher_message_list_page.dart';
import 'package:antibully_app/features/teacher/presentation/state/teacher_message_list_controller.dart';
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
    expect(find.text('RA-0000-0002'), findsNothing);
    expect(find.text('Halo Bu, saya butuh bantuan.'), findsOneWidget);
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

    expect(find.text('1 percakapan · 1 belum dibaca'), findsOneWidget);
    expect(find.textContaining('Tandai semua'), findsOneWidget);
  });

  testWidgets('tanggal pesan lama ditampilkan sebagai DD/MM', (
    WidgetTester tester,
  ) async {
    final DateTime oldMessageDate = DateTime.now().subtract(
      const Duration(days: 5),
    );
    final String expectedDate =
        '${oldMessageDate.day.toString().padLeft(2, '0')}/'
        '${oldMessageDate.month.toString().padLeft(2, '0')}';
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[
        buildClaimedReport(id: 'r1', ticketCode: 'RA-0000-0001'),
      ],
      messageList: <ReportMessage>[
        ReportMessage(
          id: 'm1',
          reportId: 'r1',
          content: 'Pesan lama',
          senderRole: ReportSenderRole.siswa,
          createdAt: oldMessageDate,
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

    expect(find.text(expectedDate), findsOneWidget);
    expect(find.textContaining('.month'), findsNothing);
  });

  testWidgets('pencarian dan filter menyaring daftar percakapan', (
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
          content: 'Pesan belum dibaca',
          senderRole: ReportSenderRole.siswa,
          createdAt: DateTime.now(),
        ),
        ReportMessage(
          id: 'm2',
          reportId: 'r2',
          content: 'Balasan guru',
          senderRole: ReportSenderRole.guru,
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

    await tester.tap(find.text('Belum dibaca'));
    await tester.pumpAndSettle();

    expect(find.text('RA-0000-0001'), findsOneWidget);
    expect(find.text('RA-0000-0002'), findsNothing);

    await tester.tap(find.text('Semua'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '0002');
    await tester.pumpAndSettle();

    expect(find.text('RA-0000-0001'), findsNothing);
    expect(find.text('RA-0000-0002'), findsOneWidget);
  });

  test('tombol tandai semua menyimpan batas baca ke repository', () async {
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

    await controller.markAllAsRead();
    expect(controller.unreadConversationCount, 0);
    expect(controller.hasUnread, isFalse);
    expect(repository.teacherReadCursors['r1'], 'm1');

    controller.dispose();
  });

  testWidgets('halaman pesan menampilkan laporan apa pun yang punya pesan', (
    WidgetTester tester,
  ) async {
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[
        Report(
          id: 'r1',
          ticketCode: 'RA-0000-0001',
          title: 'Laporan form dengan pesan',
          description: '',
          category: ReportCategory.perundungan,
          isStudentAnonymous: true,
          status: ReportStatus.open,
          origin: ReportOrigin.form,
          createdAt: DateTime.now(),
        ),
        Report(
          id: 'r2',
          ticketCode: 'RA-0000-0002',
          title: 'Laporan form tanpa pesan',
          description: '',
          category: ReportCategory.perundungan,
          isStudentAnonymous: true,
          status: ReportStatus.open,
          origin: ReportOrigin.form,
          createdAt: DateTime.now(),
        ),
      ],
      messageList: <ReportMessage>[
        ReportMessage(
          id: 'm1',
          reportId: 'r1',
          content: 'Pesan di laporan form',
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

    expect(find.text('RA-0000-0001'), findsOneWidget);
    expect(find.text('Pesan di laporan form'), findsOneWidget);
    expect(find.text('RA-0000-0002'), findsNothing);
  });

  test(
    'chat langsung tampil jika memiliki pesan meski belum diklaim',
    () async {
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
        messageList: <ReportMessage>[
          ReportMessage(
            id: 'm1',
            reportId: 'r1',
            content: 'Pesan pertama',
            senderRole: ReportSenderRole.siswa,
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
    },
  );
}
