import 'package:antibully_app/app/di/report_scope.dart';
import 'package:antibully_app/features/reports/domain/entities/report.dart';
import 'package:antibully_app/features/reports/domain/entities/report_evidence.dart';
import 'package:antibully_app/features/reports/domain/repositories/report_repository.dart';
import 'helpers/fake_report_repository.dart';
import 'package:antibully_app/features/teacher/presentation/pages/teacher_report_detail_page.dart';
import 'package:antibully_app/features/teacher/presentation/state/teacher_report_detail_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Repository tiruan untuk menguji controller Detail Laporan Guru (G4).
class _FakeReportRepository implements ReportRepository {
  _FakeReportRepository({
    this.report,
    this.updateFails = false,
    this.evidenceBeforeClaim = const <ReportEvidence>[],
    this.evidenceAfterClaim = const <ReportEvidence>[],
    this.failEvidences = false,
  });

  Report? report;
  bool updateFails;
  ReportStatus? lastStatus;

  /// Bukti yang terlihat SEBELUM laporan diklaim (simulasi RLS menyaring).
  List<ReportEvidence> evidenceBeforeClaim;

  /// Bukti yang terlihat SETELAH laporan diklaim guru (viewer sendiri).
  List<ReportEvidence> evidenceAfterClaim;

  /// Bila true, query `evidences` selalu gagal (bukan sekadar kosong).
  bool failEvidences;

  @override
  Future<ReportResult<Report>> teacherReportByTicketCode(String ticketCode) async {
    final Report? value = report;
    if (value == null) {
      return const ReportResult<Report>.failure('Laporan tidak ditemukan.');
    }
    return ReportResult<Report>.success(value);
  }

  @override
  Future<ReportResult<List<ReportEvidence>>> evidences(String reportId) async {
    if (failEvidences) {
      return const ReportResult<List<ReportEvidence>>.failure(
        'Gagal memuat daftar bukti.',
      );
    }
    final bool claimed = report?.isClaimed ?? false;
    final List<ReportEvidence> visible = claimed
        ? evidenceAfterClaim
        : evidenceBeforeClaim;
    return ReportResult<List<ReportEvidence>>.success(
      List<ReportEvidence>.of(visible),
    );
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
  const ReportEvidence evidenceR1 = ReportEvidence(
    id: 'ev-1',
    reportId: 'r-1',
    storagePath: 'r-1/1737412800000.png',
    fileName: 'layar.png',
    mimeType: 'image/png',
    fileSizeBytes: 2048,
  );

  Report buildReport({
    ReportStatus status = ReportStatus.open,
    bool isClaimed = false,
    String? assignedTeacherId,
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
      isClaimed: isClaimed,
      assignedTeacherId: assignedTeacherId,
      studentName: 'Anonymous Student',
    );
  }

  /// Memompa halaman G4 dengan viewport tinggi agar seluruh isi ListView
  /// ter-build (kartu "Bukti" berada jauh di bawah viewport default tes).
  Future<void> pumpDetailPage(
    WidgetTester tester,
    _FakeReportRepository repository,
  ) async {
    tester.view.physicalSize = const Size(720, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ReportScope(
        repository: repository,
        child: const MaterialApp(
          home: TeacherReportDetailPage(ticketCode: 'RA-7K4Q-92XM'),
        ),
      ),
    );
    await tester.pumpAndSettle();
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

    test('memuat daftar bukti nyata dari report_evidence', () async {
      final FakeReportRepository repository = FakeReportRepository(
        reports: <Report>[buildReport()],
        evidenceList: <ReportEvidence>[evidenceR1],
      );
      final TeacherReportDetailController controller =
          TeacherReportDetailController(repository);

      final bool ok = await controller.start(ticketCode: 'RA-7K4Q-92XM');

      expect(ok, isTrue);
      expect(controller.evidences, hasLength(1));
      expect(controller.evidences.first.fileName, 'layar.png');

      final ReportResult<String> url =
          await controller.downloadUrl(controller.evidences.first);
      expect(url.isSuccess, isTrue);
      expect(url.data, contains('r-1/1737412800000.png'));
    });

    test('query bukti gagal menjadi evidenceError, bukan daftar kosong', () async {
      final _FakeReportRepository repository = _FakeReportRepository(
        report: buildReport(),
        failEvidences: true,
      );
      final TeacherReportDetailController controller =
          TeacherReportDetailController(repository);

      final bool ok = await controller.start(ticketCode: 'RA-7K4Q-92XM');

      expect(ok, isTrue);
      expect(controller.evidenceError, isNotNull);
      expect(controller.evidences, isEmpty);

      // Kondisi membaik, guru mencoba ulang.
      repository.failEvidences = false;
      repository.evidenceBeforeClaim = <ReportEvidence>[evidenceR1];
      await controller.retryEvidence();

      expect(controller.evidenceError, isNull);
      expect(controller.evidences, hasLength(1));
      expect(controller.evidences.first.fileName, 'layar.png');
    });

    test('query bukti sukses tapi kosong (RLS menyaring) bukan error', () async {
      final _FakeReportRepository repository = _FakeReportRepository(
        report: buildReport(),
      );
      final TeacherReportDetailController controller =
          TeacherReportDetailController(repository);

      await controller.start(ticketCode: 'RA-7K4Q-92XM');

      // Laporan belum diklaim: RLS menyaring baris bukti → sukses, kosong.
      expect(controller.evidenceError, isNull);
      expect(controller.evidences, isEmpty);
      expect(controller.isAssignedToMe, isFalse);
    });

    test('klaim lewat saveStatus memuat ulang daftar bukti', () async {
      final _FakeReportRepository repository = _FakeReportRepository(
        report: buildReport(),
        evidenceAfterClaim: <ReportEvidence>[evidenceR1],
      );
      final TeacherReportDetailController controller =
          TeacherReportDetailController(repository);

      await controller.start(ticketCode: 'RA-7K4Q-92XM');
      expect(controller.evidences, isEmpty);

      controller.selectPendingStatus(ReportStatus.inProgress);
      final bool ok = await controller.saveStatus();

      expect(ok, isTrue);
      expect(controller.isAssignedToMe, isTrue);
      // Klaim otomatis membuka akses baca bukti → daftar ter-reload.
      expect(controller.evidenceError, isNull);
      expect(controller.evidences, hasLength(1));
      expect(controller.evidences.first.fileName, 'layar.png');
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

  testWidgets('kartu bukti: tersembunyi sebelum klaim, muncul setelah klaim', (
    WidgetTester tester,
  ) async {
    final _FakeReportRepository repository = _FakeReportRepository(
      report: buildReport(),
      evidenceAfterClaim: <ReportEvidence>[evidenceR1],
    );

    await pumpDetailPage(tester, repository);

    // Belum diklaim: pesan privasi, BUKAN "laporan lama".
    expect(find.textContaining('tersembunyi sampai'), findsOneWidget);
    expect(find.textContaining('laporan lama'), findsNothing);

    // Klaim lewat perubahan status (auto-claim, sama seperti alur nyata).
    await tester.tap(find.text('Ubah Status'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Diproses'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    // Setelah klaim: berkas langsung tampil tanpa buka ulang halaman.
    expect(find.text('Bukti (1 berkas)'), findsOneWidget);
    expect(find.text('layar.png'), findsOneWidget);
    expect(find.textContaining('laporan lama'), findsNothing);
  });

  testWidgets('kartu bukti: diklaim olehku tapi tetap kosong = laporan lama', (
    WidgetTester tester,
  ) async {
    final _FakeReportRepository repository = _FakeReportRepository(
      report: buildReport(
        isClaimed: true,
        assignedTeacherId: 'teacher-uuid',
      ),
    );

    await pumpDetailPage(tester, repository);

    expect(find.textContaining('laporan lama'), findsOneWidget);
    expect(find.textContaining('tersembunyi sampai'), findsNothing);
  });

  testWidgets('kartu bukti: gagal memuat → pesan error + tombol Coba lagi', (
    WidgetTester tester,
  ) async {
    final _FakeReportRepository repository = _FakeReportRepository(
      report: buildReport(),
      failEvidences: true,
      evidenceBeforeClaim: <ReportEvidence>[evidenceR1],
    );

    await pumpDetailPage(tester, repository);

    expect(find.textContaining('Gagal memuat daftar bukti'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);

    repository.failEvidences = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Bukti (1 berkas)'), findsOneWidget);
    expect(find.text('layar.png'), findsOneWidget);
    expect(find.textContaining('Gagal memuat daftar bukti'), findsNothing);
  });
}
