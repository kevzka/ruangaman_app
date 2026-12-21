import 'package:antibully_app/app/di/report_scope.dart';
import 'package:antibully_app/features/reports/domain/entities/report.dart';
import 'package:antibully_app/features/teacher/presentation/pages/teacher_home_page.dart';
import 'package:antibully_app/features/teacher/presentation/state/teacher_chat_room_controller.dart';
import 'package:antibully_app/features/teacher/presentation/state/teacher_home_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_report_repository.dart';

Report buildTeacherReport({
  required String id,
  required String ticketCode,
  ReportStatus status = ReportStatus.open,
  bool isClaimed = false,
  String? studentName,
  DateTime? createdAt,
  ReportOrigin origin = ReportOrigin.form,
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
    studentName: studentName ?? 'Siswa Anonim',
  );
}

void main() {
  testWidgets('menampilkan antrean open dan statistik dari database', (
    WidgetTester tester,
  ) async {
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[
        buildTeacherReport(id: 'r1', ticketCode: 'RA-0000-0001'),
        buildTeacherReport(id: 'r2', ticketCode: 'RA-0000-0002'),
        buildTeacherReport(
          id: 'r3',
          ticketCode: 'RA-0000-0003',
          status: ReportStatus.open,
          isClaimed: true,
        ),
      ],
    );

    await tester.pumpWidget(
      ReportScope(
        repository: repository,
        child: const MaterialApp(home: TeacherHomePage(name: 'Andi Prasetyo')),
      ),
    );
    await tester.pumpAndSettle();

    // Dua laporan open dari Form Laporan tampil pada blok
    // "Perlu ditindaklanjuti".
    expect(find.text('RA-0000-0001'), findsOneWidget);
    expect(find.text('RA-0000-0002'), findsOneWidget);
    // Ticket Form Laporan yang sudah diklaim tidak masuk antrean; ticket
    // tersebut ditangani di halaman "Laporan" (G3), bukan di Beranda.
    expect(find.text('RA-0000-0003'), findsNothing);

    // Statistik memakai data nyata: 2 baru, 1 sedang diproses.
    expect(find.text('2'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('Laporan Baru'), findsOneWidget);
    expect(find.text('Sedang Diproses'), findsOneWidget);
  });

  testWidgets('blok pesan belum dibaca memakai thread dari database', (
    WidgetTester tester,
  ) async {
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[
        buildTeacherReport(
          id: 'r1',
          ticketCode: 'RA-0000-0001',
          status: ReportStatus.open,
          isClaimed: true,
          origin: ReportOrigin.chat,
        ),
      ],
      messageList: <ReportMessage>[
        ReportMessage(
          id: 'm1',
          reportId: 'r1',
          content: 'Halo Bu, saya diganggu di kelas.',
          senderRole: ReportSenderRole.siswa,
          createdAt: DateTime.now(),
          senderName: 'Siswa Anonim',
        ),
        ReportMessage(
          id: 'm2',
          reportId: 'r1',
          content: 'Terima kasih sudah berani bercerita.',
          senderRole: ReportSenderRole.guru,
          createdAt: DateTime.now(),
          senderName: 'Guru Anonim',
        ),
      ],
    );

    await tester.pumpWidget(
      ReportScope(
        repository: repository,
        child: const MaterialApp(home: TeacherHomePage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pesan belum dibaca'), findsOneWidget);
    expect(find.text('RA-0000-0001'), findsOneWidget);
    expect(find.text('Terima kasih sudah berani bercerita.'), findsOneWidget);
  });

  test(
    'unread hilang saat chat dibuka dan kembali untuk pesan yang baru',
    () async {
      final List<ReportMessage> messages = <ReportMessage>[
        ReportMessage(
          id: 'm1',
          reportId: 'r1',
          content: 'Pesan awal',
          senderRole: ReportSenderRole.siswa,
          createdAt: DateTime(2026, 12, 20, 10),
        ),
        ReportMessage(
          id: 'm2',
          reportId: 'r1',
          content: 'Balasan guru',
          senderRole: ReportSenderRole.guru,
          createdAt: DateTime(2026, 12, 20, 10, 1),
        ),
        ReportMessage(
          id: 'm3',
          reportId: 'r1',
          content: 'Pesan belum dibuka',
          senderRole: ReportSenderRole.siswa,
          createdAt: DateTime(2026, 12, 20, 10, 2),
        ),
      ];
      final FakeReportRepository repository = FakeReportRepository(
        reports: <Report>[
          buildTeacherReport(
            id: 'r1',
            ticketCode: 'RA-0000-0001',
            status: ReportStatus.open,
            isClaimed: true,
            origin: ReportOrigin.chat,
          ),
        ],
        messageList: messages,
      );

      final TeacherHomeController controller = TeacherHomeController(
        repository,
      );
      await controller.start();

      expect(controller.threads.length, 1);
      expect(controller.threads.first.unreadCount, 2);
      expect(controller.unreadThreadCount, 1);
      expect(controller.newReportCount, 0);

      final TeacherChatRoomController chatController =
          TeacherChatRoomController(repository);
      await chatController.start(ticketCode: 'RA-0000-0001');
      await controller.refresh();

      expect(repository.teacherReadCursors['r1'], 'm3');
      expect(controller.threads.first.unreadCount, 0);
      expect(controller.unreadThreadCount, 0);
      expect(controller.unreadThreads, isEmpty);

      messages.add(
        ReportMessage(
          id: 'm4',
          reportId: 'r1',
          content: 'Pesan baru setelah dibaca',
          senderRole: ReportSenderRole.siswa,
          createdAt: DateTime(2026, 12, 20, 10, 3),
        ),
      );
      await controller.refresh();

      expect(controller.threads.first.unreadCount, 1);
      expect(controller.unreadThreadCount, 1);

      chatController.dispose();
      controller.dispose();
    },
  );

  test('controller membedakan antrean open dari thread yang diklaim', () async {
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[
        buildTeacherReport(id: 'r1', ticketCode: 'RA-0000-0001'),
        buildTeacherReport(
          id: 'r2',
          ticketCode: 'RA-0000-0002',
          status: ReportStatus.inProgress,
          isClaimed: true,
          origin: ReportOrigin.chat,
        ),
      ],
    );

    final TeacherHomeController controller = TeacherHomeController(repository);
    await controller.start();

    expect(controller.queue.length, 1);
    expect(controller.queue.first.ticketCode, 'RA-0000-0001');
    expect(controller.inProgressCount, 1);
    expect(controller.threads.length, 1);
    expect(controller.threads.first.ticketCode, 'RA-0000-0002');

    controller.dispose();
  });

  test('chat langsung yang belum diklaim masuk antrean chat terpisah', () async {
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[
        buildTeacherReport(
          id: 'r1',
          ticketCode: 'RA-0000-0001',
          origin: ReportOrigin.chat,
        ),
        buildTeacherReport(id: 'r2', ticketCode: 'RA-0000-0002'),
      ],
    );

    final TeacherHomeController controller = TeacherHomeController(repository);
    await controller.start();

    // Antrean form tidak memuat ticket chat.
    expect(controller.queue.length, 1);
    expect(controller.queue.first.ticketCode, 'RA-0000-0002');
    // Antrean chat memuat ticket chat yang belum ada guru yang klaim.
    expect(controller.chatQueue.length, 1);
    expect(controller.chatQueue.first.ticketCode, 'RA-0000-0001');
    expect(controller.newChatCount, 1);

    controller.dispose();
  });
}
