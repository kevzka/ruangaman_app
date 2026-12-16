import 'package:antibully_app/app/di/report_scope.dart';
import 'package:antibully_app/features/reports/domain/entities/report.dart';
import 'package:antibully_app/features/reports/domain/repositories/report_repository.dart';
import 'package:antibully_app/features/teacher/presentation/pages/teacher_report_detail_page.dart';
import 'package:antibully_app/features/teacher/presentation/state/teacher_report_detail_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Repository tiruan untuk menguji controller Detail Laporan Guru (G4).
class _FakeReportRepository implements ReportRepository {
  _FakeReportRepository({this.report, this.updateFails = false});

  Report? report;
  bool updateFails;
  ReportStatus? lastStatus;

  @override
  Future<ReportResult<Report>> teacherReportByTicketCode(String ticketCode) async {
    final Report? value = report;
    if (value == null) {
      return const ReportResult<Report>.failure('Laporan tidak ditemukan.');
    }
    return ReportResult<Report>.success(value);
  }

  @override
  Future<ReportResult<Report>> updateStatus({
    required String reportId,
    required ReportStatus status,
  }) async {
    lastStatus = status;
    if (updateFails) {
      return const ReportResult<Report>.failure('Gagal memperbarui status.');
    }
    final Report updated = Report(
      id: report!.id,
      ticketCode: report!.ticketCode,
      title: report!.title,
      description: report!.description,
      category: report!.category,
      isStudentAnonymous: report!.isStudentAnonymous,
      status: status,
      createdAt: report!.createdAt,
      isClaimed: status != ReportStatus.open,
      studentName: report!.studentName,
      teacherName: report!.teacherName,
      assignedTeacherId: status == ReportStatus.open ? null : 'teacher-uuid',
    );
    report = updated;
    return ReportResult<Report>.success(updated);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

void main() {
  Report buildReport({
    ReportStatus status = ReportStatus.open,
    String description = 'Kronologi kejadian.\n---\n'
        'Lokasi: Kelas 9B\n'
        'Waktu: 12 Nov 2025, 09:15\n'
        'Bukti: Dilampirkan',
  }) {
    return Report(
      id: 'r-1',
      ticketCode: 'RA-7K4Q-92XM',
      title: 'Laporan',
      description: description,
      category: ReportCategory.perundungan,
      isStudentAnonymous: true,
      status: status,
      createdAt: DateTime(2025, 11, 12, 9, 15),
      studentName: 'Anonymous Student',
    );
  }

  group('TeacherReportDetailController (G4)', () {
    test('memuat laporan dan mengurai metadata', () async {
      final _FakeReportRepository repository = _FakeReportRepository(
        report: buildReport(),
      );
      final TeacherReportDetailController controller =
          TeacherReportDetailController(repository);

      final bool ok = await controller.start(ticketCode: 'RA-7K4Q-92XM');

      expect(ok, isTrue);
      expect(controller.report?.ticketCode, 'RA-7K4Q-92XM');
      expect(controller.locationLabel, 'Kelas 9B');
      expect(controller.occurredAtLabel, '12 Nov 2025, 09:15');
      expect(controller.evidenceLabel, 'Dilampirkan');
      expect(controller.isLoading, isFalse);
    });

    test('gagal memuat menampilkan pesan error', () async {
      final _FakeReportRepository repository = _FakeReportRepository();
      final TeacherReportDetailController controller =
          TeacherReportDetailController(repository);

      final bool ok = await controller.start(ticketCode: 'RA-XXXX-XXXX');

      expect(ok, isFalse);
      expect(controller.report, isNull);
      expect(controller.errorMessage, isNotNull);
    });

    test('menyimpan status baru lewat repository', () async {
      final _FakeReportRepository repository = _FakeReportRepository(
        report: buildReport(),
      );
      final TeacherReportDetailController controller =
          TeacherReportDetailController(repository);
      await controller.start(ticketCode: 'RA-7K4Q-92XM');

      controller.selectPendingStatus(ReportStatus.inProgress);
      final bool ok = await controller.saveStatus();

      expect(ok, isTrue);
      expect(repository.lastStatus, ReportStatus.inProgress);
      expect(controller.report?.status, ReportStatus.inProgress);
      expect(controller.report?.isClaimed, isTrue);
      expect(controller.report?.assignedTeacherId, 'teacher-uuid');
      expect(controller.statusNotice, isNotNull);
    });

    test('kegagalan simpan status menampilkan error', () async {
      final _FakeReportRepository repository = _FakeReportRepository(
        report: buildReport(),
        updateFails: true,
      );
      final TeacherReportDetailController controller =
          TeacherReportDetailController(repository);
      await controller.start(ticketCode: 'RA-7K4Q-92XM');

      final bool ok = await controller.saveStatus();

      expect(ok, isFalse);
      expect(controller.errorMessage, isNotNull);
    });

    test('deskripsi tanpa metadata menghasilkan nilai kosong', () async {
      final _FakeReportRepository repository = _FakeReportRepository(
        report: buildReport(description: 'Kronologi singkat saja.'),
      );
      final TeacherReportDetailController controller =
          TeacherReportDetailController(repository);
      await controller.start(ticketCode: 'RA-7K4Q-92XM');

      expect(controller.locationLabel, isEmpty);
      expect(controller.occurredAtLabel, isEmpty);
      expect(controller.evidenceLabel, isEmpty);
    });
  });

  testWidgets('menampilkan error simpan status di bottom sheet', (
    WidgetTester tester,
  ) async {
    final _FakeReportRepository repository = _FakeReportRepository(
      report: buildReport(),
      updateFails: true,
    );

    await tester.pumpWidget(
      ReportScope(
        repository: repository,
        child: const MaterialApp(
          home: TeacherReportDetailPage(ticketCode: 'RA-7K4Q-92XM'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ubah Status'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Selesai'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Gagal memperbarui status.'), findsOneWidget);
  });
}
