import 'package:antibully_app/app/di/report_scope.dart';
import 'package:antibully_app/features/reports/domain/entities/report.dart';
import 'package:antibully_app/features/student/presentation/pages/student_ticket_status_page.dart';
import 'package:antibully_app/features/student/presentation/state/student_ticket_status_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_report_repository.dart';

Report buildReport({
  required String id,
  required String ticketCode,
  ReportStatus status = ReportStatus.open,
  bool isClaimed = true,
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
    isClaimed: isClaimed,
    createdAt: createdAt ?? DateTime(2025, 11, 12, 9, 15),
    studentName: 'Siswa Anonim',
    claimedAt: DateTime(2025, 11, 12, 10, 2),
    resolvedAt: status == ReportStatus.resolved
        ? DateTime(2025, 11, 13, 8, 0)
        : null,
  );
}

void main() {
  testWidgets('kode tiket tidak ditemukan menampilkan state S4 NF', (
    WidgetTester tester,
  ) async {
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[],
    );

    await tester.pumpWidget(
      ReportScope(
        repository: repository,
        child: const MaterialApp(home: StudentTicketStatusPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cek Status Tiket'), findsOneWidget);
    expect(find.text('Masukkan kode tiket'), findsOneWidget);
    expect(find.text('Cek'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'RA-0000-0000');
    await tester.tap(find.text('Cek'));
    await tester.pumpAndSettle();

    expect(find.text('Kode tidak ditemukan'), findsOneWidget);
    expect(find.textContaining('Kode dimulai dari "RA-"'), findsOneWidget);
    expect(find.text('Mulai chat baru'), findsOneWidget);
  });

  testWidgets('kegagalan server menampilkan state error dan aksi coba lagi', (
    WidgetTester tester,
  ) async {
    final FakeReportRepository repository = FakeReportRepository(
      failOnFind: true,
    );

    await tester.pumpWidget(
      ReportScope(
        repository: repository,
        child: const MaterialApp(home: StudentTicketStatusPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'RA-0000-0000');
    await tester.tap(find.text('Cek'));
    await tester.pumpAndSettle();

    expect(find.text('Gagal memeriksa kode tiket'), findsOneWidget);
    expect(find.text('Kode tidak ditemukan'), findsNothing);
    expect(find.text('Coba lagi'), findsOneWidget);
  });

  testWidgets('kode tiket ditemukan menampilkan ringkasan dan riwayat', (
    WidgetTester tester,
  ) async {
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[buildReport(id: 'r1', ticketCode: 'RA-7K4Q-92XM')],
    );

    await tester.pumpWidget(
      ReportScope(
        repository: repository,
        child: const MaterialApp(home: StudentTicketStatusPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'RA-7K4Q-92XM');
    await tester.tap(find.text('Cek'));
    await tester.pumpAndSettle();

    // Kode tiket muncul pada field input dan pada kartu ringkasan.
    expect(find.text('RA-7K4Q-92XM'), findsNWidgets(2));
    expect(find.text('Perundungan'), findsOneWidget);
    expect(find.text('Riwayat laporan'), findsOneWidget);
    expect(find.text('Laporan dikirim'), findsOneWidget);
    expect(find.text('Diproses guru'), findsOneWidget);
    expect(find.text('Selesai'), findsOneWidget);
    expect(find.text('Lanjutkan Chat'), findsOneWidget);
  });

  testWidgets('kode tiket awal langsung diperiksa saat halaman dibuka', (
    WidgetTester tester,
  ) async {
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[buildReport(id: 'r1', ticketCode: 'RA-7K4Q-92XM')],
    );

    await tester.pumpWidget(
      ReportScope(
        repository: repository,
        child: const MaterialApp(
          home: StudentTicketStatusPage(initialTicketCode: 'RA-7K4Q-92XM'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('RA-7K4Q-92XM'), findsNWidgets(2));
    expect(find.text('Riwayat laporan'), findsOneWidget);
    expect(find.text('Lanjutkan Chat'), findsOneWidget);
  });

  test('controller berpindah ke state notFound bila kode salah', () async {
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[],
    );
    final StudentTicketStatusController controller =
        StudentTicketStatusController(repository);

    await controller.check('RA-0000-0000');

    expect(controller.state, TicketStatusState.notFound);
    expect(controller.report, isNull);
    expect(controller.isNotFound, isTrue);

    controller.dispose();
  });

  test('gangguan pencarian tiket menampilkan error, bukan notFound', () async {
    final FakeReportRepository repository = FakeReportRepository(
      failOnFind: true,
    );
    final StudentTicketStatusController controller =
        StudentTicketStatusController(repository);

    await controller.check('RA-0000-0000');

    expect(controller.state, TicketStatusState.error);
    expect(controller.isNotFound, isFalse);
    expect(controller.errorMessage, 'Gagal terhubung ke server.');

    controller.dispose();
  });

  test('controller berpindah ke state found bila kode valid', () async {
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[buildReport(id: 'r1', ticketCode: 'RA-7K4Q-92XM')],
    );
    final StudentTicketStatusController controller =
        StudentTicketStatusController(repository);

    await controller.check('RA-7K4Q-92XM');

    expect(controller.state, TicketStatusState.found);
    expect(controller.report?.ticketCode, 'RA-7K4Q-92XM');
    expect(controller.isFound, isTrue);

    controller.dispose();
  });
}
