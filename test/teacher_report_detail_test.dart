import 'package:antibully_app/app/di/report_scope.dart';
import 'package:antibully_app/features/reports/domain/entities/report.dart';
import 'package:antibully_app/features/reports/domain/entities/report_evidence.dart';
import 'package:antibully_app/features/reports/domain/repositories/report_repository.dart';
import 'helpers/fake_report_repository.dart';
import 'package:antibully_app/features/teacher/presentation/pages/teacher_report_detail_page.dart';
import 'package:antibully_app/features/teacher/presentation/state/teacher_report_detail_controller.dart';
import 'package:antibully_app/features/teacher/presentation/widgets/teacher_report_evidence_image.dart';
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

  /// Bukti yang terlihat SEBELUM laporan diklaim. Sejak migration
  /// `teacher_evidence_unclaimed_read`, semua guru dapat melihat bukti
  /// tiket yang belum diklaim.
  List<ReportEvidence> evidenceBeforeClaim;

  /// Bukti yang terlihat SETELAH laporan diklaim oleh guru yang sedang
  /// login (viewer sendiri).
  List<ReportEvidence> evidenceAfterClaim;

  /// Bila true, query `evidences` selalu gagal (bukan sekadar kosong).
  bool failEvidences;

  @override
  Future<ReportResult<Report>> teacherReportByTicketCode(
    String ticketCode,
  ) async {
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
    // Simulasi RLS migration `teacher_evidence_unclaimed_read`:
    // - Belum diklaim -> semua guru melihat bukti ([evidenceBeforeClaim]).
    // - Diklaim oleh guru yang sedang login (assigned id terisi) ->
    //   [evidenceAfterClaim].
    // - Diklaim guru lain (assigned id ter-mask null) -> tidak ada yang
    //   terlihat.
    final Report current = report!;
    final List<ReportEvidence> visible;
    if (!current.isClaimed) {
      visible = evidenceBeforeClaim;
    } else if (current.assignedTeacherId != null) {
      visible = evidenceAfterClaim;
    } else {
      visible = const <ReportEvidence>[];
    }
    return ReportResult<List<ReportEvidence>>.success(
      List<ReportEvidence>.of(visible),
    );
  }

  @override
  Future<ReportResult<String>> evidenceDownloadUrl(
    String storagePath, {
    int expiresInSeconds = 3600,
  }) async {
    return ReportResult<String>.success(
      'https://example.test/signed/${Uri.encodeComponent(storagePath)}',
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
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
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
    String description =
        'Kronologi kejadian.\n---\n'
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
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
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

      final ReportResult<String> url = await controller.downloadUrl(
        controller.evidences.first,
      );
      expect(url.isSuccess, isTrue);
      expect(url.data, contains('r-1/1737412800000.png'));
    });

    test(
      'query bukti gagal menjadi evidenceError, bukan daftar kosong',
      () async {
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
      },
    );

    test(
      'memuat bukti untuk guru SEBELUM laporan diklaim (migration unclaimed '
      'read)',
      () async {
        final _FakeReportRepository repository = _FakeReportRepository(
          report: buildReport(),
          evidenceBeforeClaim: <ReportEvidence>[evidenceR1],
        );
        final TeacherReportDetailController controller =
            TeacherReportDetailController(repository);

        final bool ok = await controller.start(ticketCode: 'RA-7K4Q-92XM');

        expect(ok, isTrue);
        expect(controller.report?.isClaimed, isFalse);
        expect(controller.evidenceError, isNull);
        expect(controller.evidences, hasLength(1));
        expect(controller.evidences.first.fileName, 'layar.png');
      },
    );

    test(
      'query bukti sukses tapi kosong (tidak ada berkas tercatat) bukan '
      'error',
      () async {
        final _FakeReportRepository repository = _FakeReportRepository(
          report: buildReport(),
        );
        final TeacherReportDetailController controller =
            TeacherReportDetailController(repository);

        await controller.start(ticketCode: 'RA-7K4Q-92XM');

        // Laporan belum diklaim dan memang tidak ada berkas tercatat:
        // sukses dengan daftar kosong, bukan error.
        expect(controller.evidenceError, isNull);
        expect(controller.evidences, isEmpty);
        expect(controller.isAssignedToMe, isFalse);
      },
    );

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
      // Keadaan klaim berubah -> daftar bukti ter-reload tanpa buka ulang.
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

  testWidgets('kartu bukti: berkas tampil untuk guru SEBELUM klaim', (
    WidgetTester tester,
  ) async {
    final _FakeReportRepository repository = _FakeReportRepository(
      report: buildReport(),
      evidenceBeforeClaim: <ReportEvidence>[evidenceR1],
      evidenceAfterClaim: <ReportEvidence>[evidenceR1],
    );

    await pumpDetailPage(tester, repository);

    // Belum diklaim: berkas langsung tampil, TANPA pesan "tersembunyi".
    expect(_reportClaimed(repository), isFalse);
    expect(find.text('Bukti (1 berkas)'), findsOneWidget);
    expect(find.byType(TeacherReportEvidenceImage), findsOneWidget);
    expect(find.textContaining('tersembunyi'), findsNothing);

    // Klaim lewat perubahan status (auto-claim, sama seperti alur nyata):
    // berkas tetap tampil setelah klaim.
    await tester.tap(find.text('Ubah Status'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Diproses'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Bukti (1 berkas)'), findsOneWidget);
    expect(find.byType(TeacherReportEvidenceImage), findsOneWidget);
    expect(find.textContaining('tersembunyi'), findsNothing);
  });

  testWidgets(
    'kartu bukti: belum diklaim tapi kosong -> bukan pesan tersembunyi',
    (WidgetTester tester) async {
      final _FakeReportRepository repository = _FakeReportRepository(
        report: buildReport(),
      );

      await pumpDetailPage(tester, repository);

      // Guru sudah dapat membaca semua bukti tiket belum diklaim, jadi
      // daftar kosong berarti berkasnya memang tidak tercatat.
      expect(find.textContaining('tersembunyi'), findsNothing);
      expect(find.textContaining('tidak ditemukan'), findsOneWidget);
      expect(
        find.textContaining('hanya dapat dilihat guru yang menangani'),
        findsNothing,
      );
    },
  );

  testWidgets('kartu bukti: diklaim guru lain -> berkas tidak terlihat', (
    WidgetTester tester,
  ) async {
    // Guru lain yang membaca tiket yang sudah diklaim melihat
    // assigned_teacher_id sebagai null (masking) -> RLS menyembunyikan
    // bukti.
    final _FakeReportRepository repository = _FakeReportRepository(
      report: buildReport(isClaimed: true),
    );

    await pumpDetailPage(tester, repository);

    expect(
      find.textContaining('hanya dapat dilihat guru yang menangani'),
      findsOneWidget,
    );
    expect(find.textContaining('laporan lama'), findsNothing);
    expect(find.textContaining('tersembunyi sampai'), findsNothing);
  });

  testWidgets('kartu bukti: diklaim olehku tapi tetap kosong = laporan lama', (
    WidgetTester tester,
  ) async {
    final _FakeReportRepository repository = _FakeReportRepository(
      report: buildReport(isClaimed: true, assignedTeacherId: 'teacher-uuid'),
    );

    await pumpDetailPage(tester, repository);

    expect(find.textContaining('laporan lama'), findsOneWidget);
    expect(find.textContaining('tersembunyi'), findsNothing);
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
    expect(find.byType(TeacherReportEvidenceImage), findsOneWidget);
    expect(find.textContaining('Gagal memuat daftar bukti'), findsNothing);
  });
}

/// Helper kecil untuk asersi state claim pada repository tiruan.
bool _reportClaimed(_FakeReportRepository repository) {
  return repository.report?.isClaimed ?? false;
}
