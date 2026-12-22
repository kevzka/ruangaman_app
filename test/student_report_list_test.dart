import 'package:antibully_app/app/di/report_scope.dart';
import 'package:antibully_app/features/reports/domain/entities/report.dart';
import 'package:antibully_app/features/student/presentation/pages/student_report_list_page.dart';
import 'package:antibully_app/features/student/presentation/state/student_report_list_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_report_repository.dart';

Report buildReport({
  required String id,
  required String ticketCode,
  required String title,
  ReportStatus status = ReportStatus.open,
}) {
  return Report(
    id: id,
    ticketCode: ticketCode,
    title: title,
    description: 'Cerita singkat.',
    category: ReportCategory.perundungan,
    isStudentAnonymous: true,
    status: status,
    createdAt: DateTime(2025, 11, 12, 9, 15),
    studentName: 'Siswa Anonim',
  );
}

void main() {
  testWidgets('halaman menampilkan daftar laporan dan jumlah laporan', (
    WidgetTester tester,
  ) async {
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[
        buildReport(
          id: 'r1',
          ticketCode: 'RA-7K4Q-92XM',
          title: 'Perundungan di kelas',
          status: ReportStatus.inProgress,
        ),
        buildReport(
          id: 'r2',
          ticketCode: 'RA-2M8X-11KD',
          title: 'Perundungan di koridor',
          status: ReportStatus.resolved,
        ),
        buildReport(
          id: 'r3',
          ticketCode: 'RA-9QT7-43PL',
          title: 'Bullying online',
        ),
      ],
    );

    await tester.pumpWidget(
      ReportScope(
        repository: repository,
        child: const MaterialApp(home: StudentReportListPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Laporan Saya'), findsOneWidget);
    expect(find.text('3 laporan yang kamu kirim'), findsOneWidget);

    // Kartu laporan: judul, badge status, kode tiket, pesan sistem.
    expect(find.text('Perundungan di kelas'), findsOneWidget);
    expect(find.text('Perundungan di koridor'), findsOneWidget);
    expect(find.text('Bullying online'), findsOneWidget);
    expect(find.text('Diproses'), findsNWidgets(2));
    expect(find.text('Selesai'), findsNWidgets(2));
    expect(find.text('Baru'), findsNWidgets(2));
    expect(find.text('Kode tiket RA-7K4Q-92XM'), findsOneWidget);
    expect(find.text('Guru sudah menangani laporanmu.'), findsOneWidget);
    expect(find.text('Status laporan diubah menjadi Selesai.'), findsOneWidget);
    expect(
      find.text('Laporan baru dikirim, menunggu ditinjau.'),
      findsOneWidget,
    );

    // Blok bantuan.
    await tester.scrollUntilVisible(
      find.text('Butuh bantuan?'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Butuh bantuan?'), findsOneWidget);
    expect(
      find.text('Hubungi guru kapan pun lewat menu Chat.'),
      findsOneWidget,
    );
  });

  testWidgets('halaman menampilkan state kosong bila tidak ada laporan', (
    WidgetTester tester,
  ) async {
    final FakeReportRepository repository = FakeReportRepository();

    await tester.pumpWidget(
      ReportScope(
        repository: repository,
        child: const MaterialApp(home: StudentReportListPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum ada laporan'), findsOneWidget);
    expect(find.text('0 laporan yang kamu kirim'), findsOneWidget);
  });

  testWidgets('pencarian dan filter status membatasi daftar laporan', (
    WidgetTester tester,
  ) async {
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[
        buildReport(
          id: 'r1',
          ticketCode: 'RA-7K4Q-92XM',
          title: 'Laporan baru',
        ),
        buildReport(
          id: 'r2',
          ticketCode: 'RA-2M8X-11KD',
          title: 'Laporan selesai',
          status: ReportStatus.resolved,
        ),
      ],
    );

    await tester.pumpWidget(
      ReportScope(
        repository: repository,
        child: const MaterialApp(home: StudentReportListPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'ra-7k4q');
    await tester.pumpAndSettle();
    expect(find.text('Laporan baru'), findsOneWidget);
    expect(find.text('Laporan selesai'), findsNothing);

    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Selesai').first);
    await tester.pumpAndSettle();
    expect(find.text('Laporan selesai'), findsOneWidget);
    expect(find.text('Laporan baru'), findsNothing);
  });

  testWidgets('menampilkan detail status di daftar laporan saat dipilih', (
    WidgetTester tester,
  ) async {
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[
        buildReport(
          id: 'r1',
          ticketCode: 'RA-7K4Q-92XM',
          title: 'Laporan satu',
        ),
      ],
    );
    await tester.pumpWidget(
      ReportScope(
        repository: repository,
        child: const MaterialApp(home: StudentReportListPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Laporan satu'));
    await tester.pumpAndSettle();

    expect(find.text('Laporan Saya'), findsOneWidget);
    expect(find.text('RA-7K4Q-92XM'), findsOneWidget);
    expect(find.text('Riwayat laporan'), findsOneWidget);
    expect(find.text('Lanjutkan Chat'), findsOneWidget);
    expect(find.text('Kembali ke daftar laporan'), findsOneWidget);

    await tester.tap(find.text('Kembali ke daftar laporan'));
    await tester.pumpAndSettle();
    expect(find.text('Laporan satu'), findsOneWidget);
  });

  test('controller memuat laporan dari repository', () async {
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[
        buildReport(id: 'r1', ticketCode: 'RA-1', title: 'Laporan satu'),
      ],
    );
    final StudentReportListController controller = StudentReportListController(
      repository,
    );

    await controller.start();

    expect(controller.reports.length, 1);
    expect(controller.reportCount, 1);
    expect(controller.isLoading, isFalse);
    expect(controller.errorMessage, isNull);

    controller.dispose();
  });
}
