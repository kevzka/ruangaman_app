import 'dart:async';

import 'package:antibully_app/app/di/report_scope.dart';
import 'package:antibully_app/features/reports/domain/entities/report.dart';
import 'package:antibully_app/features/reports/presentation/state/chat_room_controller.dart';
import 'package:antibully_app/features/student/presentation/pages/student_chat_list_page.dart';
import 'package:antibully_app/features/student/presentation/state/student_chat_list_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_report_repository.dart';

Report buildReport({
  required String id,
  required String ticketCode,
  ReportStatus status = ReportStatus.open,
  bool isClaimed = true,
  String? teacherName,
  String? preview,
  DateTime? createdAt,
  ReportOrigin origin = ReportOrigin.chat,
}) {
  return Report(
    id: id,
    ticketCode: ticketCode,
    title: 'Laporan $id',
    description: 'Cerita singkat.',
    category: ReportCategory.perundungan,
    isStudentAnonymous: true,
    status: status,
    isClaimed: isClaimed,
    origin: origin,
    createdAt: createdAt ?? DateTime.now(),
    studentName: 'Siswa Anonim',
    teacherName: teacherName,
    lastMessagePreview: preview,
  );
}

ReportMessage buildTeacherMessage({
  required String id,
  required String reportId,
  DateTime? createdAt,
}) {
  return ReportMessage(
    id: id,
    reportId: reportId,
    content: 'Balasan guru',
    senderRole: ReportSenderRole.guru,
    createdAt: createdAt ?? DateTime.now(),
  );
}

ReportMessage buildStudentMessage({
  required String id,
  required String reportId,
}) {
  return ReportMessage(
    id: id,
    reportId: reportId,
    content: 'Pesan siswa',
    senderRole: ReportSenderRole.siswa,
    createdAt: DateTime.now(),
  );
}

void main() {
  test(
    'realtime siswa memperbarui daftar dengan laporan milik siswa',
    () async {
      final StreamController<List<Report>> updates =
          StreamController<List<Report>>.broadcast();
      final FakeReportRepository repository = FakeReportRepository(
        reports: <Report>[
          buildReport(id: 'r1', ticketCode: 'RA-0000-0001'),
          buildReport(id: 'r2', ticketCode: 'RA-0000-0002'),
        ],
        messageList: <ReportMessage>[
          buildTeacherMessage(id: 'm1', reportId: 'r1'),
          buildTeacherMessage(id: 'm2', reportId: 'r2'),
        ],
        myReportsUpdates: updates.stream,
      );
      final StudentChatListController controller = StudentChatListController(
        repository,
      );

      await controller.start();
      updates.add(<Report>[buildReport(id: 'r2', ticketCode: 'RA-0000-0002')]);
      await Future<void>.delayed(Duration.zero);

      expect(
        controller.reports.map((Report report) => report.ticketCode),
        <String>['RA-0000-0002'],
      );

      await updates.close();
      controller.dispose();
    },
  );

  testWidgets('menampilkan daftar percakapan dan jumlah percakapan', (
    WidgetTester tester,
  ) async {
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[
        buildReport(
          id: 'r1',
          ticketCode: 'RA-0000-0001',
          preview: 'Halo, saya sudah membaca laporanmu.',
        ),
        buildReport(
          id: 'r2',
          ticketCode: 'RA-0000-0002',
          status: ReportStatus.open,
          isClaimed: false,
          teacherName: null,
          preview: 'Apakah kamu sudah mencoba membicarakannya?',
        ),
        buildReport(
          id: 'r3',
          ticketCode: 'RA-0000-0003',
          origin: ReportOrigin.form,
        ),
      ],
      messageList: <ReportMessage>[
        buildTeacherMessage(id: 'm1', reportId: 'r1'),
        buildTeacherMessage(id: 'm2', reportId: 'r2'),
        buildTeacherMessage(id: 'm3', reportId: 'r3'),
      ],
    );

    await tester.pumpWidget(
      ReportScope(
        repository: repository,
        child: const MaterialApp(home: StudentChatListPage()),
      ),
    );
    await tester.pumpAndSettle();

    // Label 'Chat' muncul di header dan di item bottom nav.
    expect(find.text('Chat'), findsNWidgets(2));
    expect(find.text('3 percakapan'), findsOneWidget);
    expect(find.text('RA-0000-0001'), findsOneWidget);
    expect(find.text('RA-0000-0002'), findsOneWidget);
    expect(find.text('RA-0000-0003'), findsOneWidget);
    expect(find.text('Halo, saya sudah membaca laporanmu.'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Mulai Chat Baru'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Mulai Chat Baru'), findsOneWidget);
  });

  testWidgets('judul kartu hanya menampilkan kode tiket, bukan nama guru', (
    WidgetTester tester,
  ) async {
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[
        buildReport(
          id: 'r1',
          ticketCode: 'RA-0000-0001',
          teacherName: 'Anonymous Teacher',
        ),
      ],
      messageList: <ReportMessage>[
        buildTeacherMessage(id: 'm1', reportId: 'r1'),
      ],
    );

    await tester.pumpWidget(
      ReportScope(
        repository: repository,
        child: const MaterialApp(home: StudentChatListPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('RA-0000-0001'), findsOneWidget);
    expect(find.text('Guru Anonim'), findsNothing);
    expect(find.text('Anonymous Teacher'), findsNothing);
  });

  testWidgets('tanggal percakapan lama menampilkan hari dan bulan', (
    WidgetTester tester,
  ) async {
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[
        buildReport(
          id: 'r1',
          ticketCode: 'RA-0000-0001',
          createdAt: DateTime(2020, 2, 3),
        ),
      ],
      messageList: <ReportMessage>[
        buildTeacherMessage(id: 'm1', reportId: 'r1'),
      ],
    );

    await tester.pumpWidget(
      ReportScope(
        repository: repository,
        child: const MaterialApp(home: StudentChatListPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('03/02'), findsOneWidget);
  });

  testWidgets('pencarian kode tiket dan filter keterbacaan bekerja', (
    WidgetTester tester,
  ) async {
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[
        buildReport(id: 'r1', ticketCode: 'RA-0000-0001'),
        buildReport(
          id: 'r2',
          ticketCode: 'RA-0000-0002',
          status: ReportStatus.open,
          isClaimed: false,
        ),
      ],
      messageList: <ReportMessage>[
        buildTeacherMessage(id: 'm1', reportId: 'r1'),
        buildStudentMessage(id: 'm2', reportId: 'r2'),
      ],
    );

    await tester.pumpWidget(
      ReportScope(
        repository: repository,
        child: const MaterialApp(home: StudentChatListPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'ra-0000-0002');
    await tester.pumpAndSettle();
    expect(find.text('RA-0000-0002'), findsOneWidget);
    expect(find.text('RA-0000-0001'), findsNothing);

    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Belum dibaca'));
    await tester.pumpAndSettle();
    expect(find.text('RA-0000-0001'), findsOneWidget);
    expect(find.text('RA-0000-0002'), findsNothing);
  });

  testWidgets('hanya menampilkan laporan yang punya pesan tersimpan', (
    WidgetTester tester,
  ) async {
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[
        buildReport(id: 'with-message', ticketCode: 'RA-0000-0001'),
        buildReport(id: 'without-message', ticketCode: 'RA-0000-0002'),
      ],
      messageList: <ReportMessage>[
        buildTeacherMessage(id: 'm1', reportId: 'with-message'),
      ],
    );

    await tester.pumpWidget(
      ReportScope(
        repository: repository,
        child: const MaterialApp(home: StudentChatListPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 percakapan'), findsOneWidget);
    expect(find.text('RA-0000-0001'), findsOneWidget);
    expect(find.text('RA-0000-0002'), findsNothing);
  });

  test(
    'refresh hanya menampilkan laporan yang punya pesan tersimpan',
    () async {
      final FakeReportRepository repository = FakeReportRepository(
        reports: <Report>[
          buildReport(id: 'r1', ticketCode: 'RA-0000-0001'),
          buildReport(id: 'r2', ticketCode: 'RA-0000-0002'),
        ],
        messageList: <ReportMessage>[
          buildTeacherMessage(id: 'm1', reportId: 'r1'),
        ],
      );
      final StudentChatListController controller = StudentChatListController(
        repository,
      );

      await controller.start();
      expect(
        controller.reports.map((Report report) => report.ticketCode),
        <String>['RA-0000-0001'],
      );

      repository.messageList.add(buildTeacherMessage(id: 'm2', reportId: 'r2'));
      await controller.refresh();

      expect(
        controller.reports.map((Report report) => report.ticketCode),
        <String>['RA-0000-0001', 'RA-0000-0002'],
      );
      controller.dispose();
    },
  );

  test('penanda belum dibaca mengikuti balasan guru dan status baca', () async {
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[buildReport(id: 'r1', ticketCode: 'RA-0000-0001')],
      messageList: <ReportMessage>[
        buildTeacherMessage(id: 'm1', reportId: 'r1'),
      ],
    );

    final StudentChatListController controller = StudentChatListController(
      repository,
    );
    final Report report = repository.reports.first;

    await controller.start();
    expect(controller.isUnread(report), isTrue);

    final ChatRoomController chatController = ChatRoomController(repository);
    await chatController.start(ticketCode: report.ticketCode);
    await Future<void>.delayed(Duration.zero);
    await controller.refresh();
    expect(controller.isUnread(report), isFalse);
    expect(repository.studentReadCursors[report.id], 'm1');

    final StudentChatListController reopenedController =
        StudentChatListController(repository);
    await reopenedController.start();
    expect(reopenedController.isUnread(report), isFalse);

    repository.messageList.add(
      buildTeacherMessage(
        id: 'm2',
        reportId: report.id,
        createdAt: DateTime.now().add(const Duration(seconds: 1)),
      ),
    );
    await controller.refresh();
    expect(controller.isUnread(report), isTrue);

    reopenedController.dispose();
    chatController.dispose();
    controller.dispose();
  });

  test('status belum dibaca mengikuti pembaruan realtime', () async {
    final StreamController<List<String>> updates =
        StreamController<List<String>>.broadcast();
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[buildReport(id: 'r1', ticketCode: 'RA-0000-0001')],
      studentUnreadReportUpdates: updates.stream,
    );
    final StudentChatListController controller = StudentChatListController(
      repository,
    );

    await controller.start();
    expect(controller.isUnread(repository.reports.first), isFalse);

    updates.add(<String>['r1']);
    await Future<void>.delayed(Duration.zero);
    expect(controller.isUnread(repository.reports.first), isTrue);

    updates.add(<String>[]);
    await Future<void>.delayed(Duration.zero);
    expect(controller.isUnread(repository.reports.first), isFalse);

    await updates.close();
    controller.dispose();
  });

  test(
    'laporan yang diklaim tanpa balasan guru tidak ditandai belum dibaca',
    () async {
      final FakeReportRepository repository = FakeReportRepository(
        reports: <Report>[buildReport(id: 'r1', ticketCode: 'RA-0000-0001')],
      );

      final StudentChatListController controller = StudentChatListController(
        repository,
      );

      await controller.start();
      expect(controller.isUnread(repository.reports.first), isFalse);

      controller.dispose();
    },
  );
}
