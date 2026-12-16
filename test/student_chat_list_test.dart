import 'dart:async';

import 'package:antibully_app/app/di/report_scope.dart';
import 'package:antibully_app/features/reports/domain/entities/report.dart';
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
    expect(find.text('2 percakapan'), findsOneWidget);
    expect(find.text('RA-0000-0001'), findsOneWidget);
    expect(find.text('RA-0000-0002'), findsOneWidget);
    expect(find.text('Halo, saya sudah membaca laporanmu.'), findsOneWidget);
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

  test('penanda belum dibaca hilang setelah percakapan dibuka', () {
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[buildReport(id: 'r1', ticketCode: 'RA-0000-0001')],
    );

    final StudentChatListController controller = StudentChatListController(
      repository,
    );
    final Report report = repository.reports.first;

    expect(controller.isUnread(report), isTrue);
    controller.markAsRead(report.id);
    expect(controller.isUnread(report), isFalse);

    controller.dispose();
  });

  test('laporan yang belum ditangani guru tidak ditandai belum dibaca', () {
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[
        buildReport(
          id: 'r1',
          ticketCode: 'RA-0000-0001',
          status: ReportStatus.open,
          isClaimed: false,
        ),
      ],
    );

    final StudentChatListController controller = StudentChatListController(
      repository,
    );

    expect(controller.isUnread(repository.reports.first), isFalse);

    controller.dispose();
  });
}
