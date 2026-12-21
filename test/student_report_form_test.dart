import 'package:antibully_app/features/reports/domain/entities/report.dart';
import 'package:antibully_app/app/di/report_scope.dart';
import 'package:antibully_app/features/student/presentation/pages/student_report_form_page.dart';
import 'package:antibully_app/features/student/presentation/state/student_report_form_controller.dart';
import 'package:antibully_app/features/student/presentation/widgets/report_form_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_report_repository.dart';

void main() {
  testWidgets('bukti terlampir bisa dibatalkan', (WidgetTester tester) async {
    bool removed = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ReportEvidenceUploader(
            hasEvidence: true,
            onPick: () {},
            onRemove: () => removed = true,
          ),
        ),
      ),
    );

    expect(find.text('Bukti terlampir'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    expect(removed, isTrue);
  });

  Report buildReport() {
    return Report(
      id: 'r-1',
      ticketCode: 'RA-TEST-0001',
      title: 'Judul',
      description: 'Deskripsi',
      category: ReportCategory.perundungan,
      isStudentAnonymous: true,
      status: ReportStatus.open,
      createdAt: DateTime(2025, 11, 12, 9, 15),
    );
  }

  group('StudentReportFormController', () {
    test('langkah 1 gagal bila jenis kejadian belum dipilih', () {
      final StudentReportFormController controller =
          StudentReportFormController(repository: FakeReportRepository());

      expect(controller.next(), isFalse);
      expect(controller.invalidField, 'incidentType');
      expect(controller.step, 1);
    });

    test('langkah 1 gagal bila lokasi belum dipilih', () {
      final StudentReportFormController controller =
          StudentReportFormController(repository: FakeReportRepository());
      controller.selectIncidentType(ReportIncidentType.verbal);

      expect(controller.next(), isFalse);
      expect(controller.invalidField, 'location');
      expect(controller.step, 1);
    });

    test('langkah 1 sukses bila jenis dan lokasi terisi', () {
      final StudentReportFormController controller =
          StudentReportFormController(repository: FakeReportRepository());
      controller.selectIncidentType(ReportIncidentType.verbal);
      controller.selectLocation(kReportLocationOptions.first);

      expect(controller.next(), isTrue);
      expect(controller.step, 2);
      expect(controller.invalidField, isNull);
    });

    test('lokasi lainnya wajib diisi dan masuk ke ringkasan', () {
      final StudentReportFormController controller =
          StudentReportFormController(repository: FakeReportRepository());
      controller.selectIncidentType(ReportIncidentType.verbal);
      controller.selectLocation(kReportLocationOptions.last);

      expect(controller.next(), isFalse);
      expect(controller.invalidField, 'otherLocation');

      controller.setOtherLocationDetail('  Ruang musik  ');
      expect(controller.next(), isTrue);
      expect(controller.summaryLocationLabel, 'Lainnya - Ruang musik');
    });

    test('langkah 2 gagal bila kronologi kosong', () {
      final StudentReportFormController controller =
          StudentReportFormController(repository: FakeReportRepository());
      controller.selectIncidentType(ReportIncidentType.verbal);
      controller.selectLocation(kReportLocationOptions.first);
      controller.next();

      expect(controller.next(), isFalse);
      expect(controller.invalidField, 'narrative');
      expect(controller.step, 2);
    });

    test('kronologi dipotong pada 500 karakter', () {
      final StudentReportFormController controller =
          StudentReportFormController(repository: FakeReportRepository());
      controller.setNarrative('a' * 600);

      expect(controller.narrativeLength, 500);
      expect(controller.narrativeRemaining, 0);
    });

    test('langkah 3 menampilkan ringkasan dari isian langkah sebelumnya', () {
      final StudentReportFormController controller =
          StudentReportFormController(repository: FakeReportRepository());
      controller.selectIncidentType(ReportIncidentType.verbal);
      controller.selectLocation(kReportLocationOptions.first);
      controller.setNarrative('Dia komentar kasar di kelas.');
      controller.next();
      controller.next();

      expect(controller.step, 3);
      expect(controller.summaryCategoryLabel, 'Verbal');
      expect(controller.summaryLocationLabel, 'Kelas - Kelas 9B');
      expect(controller.summaryEvidenceLabel, 'Tidak dilampirkan');
    });

    test('submit membuat laporan anonim lewat repository', () async {
      final FakeReportRepository repository = FakeReportRepository(
        createdReport: buildReport(),
      );
      final StudentReportFormController controller =
          StudentReportFormController(repository: repository);
      controller.selectIncidentType(ReportIncidentType.verbal);
      controller.selectLocation(kReportLocationOptions.first);
      controller.setNarrative('Dia komentar kasar di kelas.');
      controller.next();
      controller.next();

      final Report? report = await controller.submit();

      expect(report, isNotNull);
      expect(repository.createdReportTitle, 'Dia komentar kasar di kelas.');
      expect(controller.isSubmitting, isFalse);
      expect(controller.errorMessage, isNull);
    });

    test('submit gagal menyimpan pesan error', () async {
      final StudentReportFormController controller =
          StudentReportFormController(repository: FakeReportRepository());
      controller.setNarrative('Cerita');

      final Report? report = await controller.submit();

      expect(report, isNull);
      expect(controller.errorMessage, isNotNull);
    });

    test('back hanya bisa dipakai dari langkah 2 ke bawah', () {
      final StudentReportFormController controller =
          StudentReportFormController(repository: FakeReportRepository());

      controller.back();
      expect(controller.step, 1);

      controller.selectIncidentType(ReportIncidentType.verbal);
      controller.selectLocation(kReportLocationOptions.first);
      controller.next();
      controller.back();
      expect(controller.step, 1);
    });

    test('format waktu kejadian mengikuti gaya prototype Figma', () {
      expect(
        StudentReportFormController.formatOccurredAt(
          DateTime(2025, 11, 12, 9, 5),
        ),
        '12 Nov 2025, 09:05',
      );
    });
  });

  testWidgets('kronologi tetap tampil setelah kembali dari langkah ringkasan', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ReportScope(
        repository: FakeReportRepository(),
        child: const MaterialApp(home: StudentReportFormPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Verbal'));
    await tester.tap(find.text('Pilih lokasi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kelas - Kelas 9B'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();

    const String narrative = 'Kejadian terjadi di ruang musik.';
    await tester.enterText(find.byType(TextField), narrative);
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.chevron_left_rounded).first);
    await tester.pumpAndSettle();

    final TextField field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller?.text, narrative);
  });

  testWidgets('lokasi lainnya bisa diisi dan muncul pada ringkasan', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ReportScope(
        repository: FakeReportRepository(),
        child: const MaterialApp(home: StudentReportFormPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Verbal'));
    await tester.tap(find.text('Pilih lokasi'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lainnya').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(
      find.text('Wajib isi lokasi atau platform lainnya.'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField), 'Lapangan belakang');
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Saya melihat kejadian.');
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();

    expect(find.text('Lainnya - Lapangan belakang'), findsOneWidget);
  });
}
