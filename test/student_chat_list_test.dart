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
  ReportStatus status = ReportStatus.claimed,
  String? teacherName,
  String? preview,
  DateTime? createdAt,
}) {
  return Report(
    id: id,
    ticketCode: ticketCode,
    title: 'Laporan $id',
    description: 'Cerita singkat.',
    category: ReportCategory.perundungan,
    isStudentAnonymous: true,
    status: status,
    createdAt: createdAt ?? DateTime.now(),
    studentName: 'Siswa Anonim',
    teacherName: teacherName,
    lastMessagePreview: preview,
  );
}

void main() {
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
    expect(find.text('Halo, saya sudah membaca laporanmu.'), findsOneWidget);
    expect(find.text('Mulai Chat Baru'), findsOneWidget);
  });

  testWidgets('nama guru dimasking menjadi "Guru Anonim"', (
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

    expect(find.text('Guru Anonim'), findsOneWidget);
    expect(find.text('Anonymous Teacher'), findsNothing);
  });

  test('penanda belum dibaca hilang setelah percakapan dibuka', () {
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[
        buildReport(id: 'r1', ticketCode: 'RA-0000-0001'),
      ],
    );

    final StudentChatListController controller =
        StudentChatListController(repository);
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
        ),
      ],
    );

    final StudentChatListController controller =
        StudentChatListController(repository);

    expect(controller.isUnread(repository.reports.first), isFalse);

    controller.dispose();
  });
}
