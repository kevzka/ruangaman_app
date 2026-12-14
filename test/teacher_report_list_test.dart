import 'package:antibully_app/features/reports/domain/entities/report.dart';
import 'package:antibully_app/features/reports/domain/repositories/report_repository.dart';
import 'package:antibully_app/features/teacher/presentation/state/teacher_report_list_controller.dart';
import 'package:flutter_test/flutter_test.dart';

/// Repository tiruan untuk menguji controller Daftar Laporan Guru (G3).
class _FakeReportRepository implements ReportRepository {
  _FakeReportRepository({List<Report>? reports, this.fails = false})
    : reports = reports ?? <Report>[];

  List<Report> reports;
  bool fails;

  @override
  Future<ReportResult<List<Report>>> teacherReports() async {
    if (fails) {
      return const ReportResult<List<Report>>.failure('Gagal memuat laporan.');
    }
    return ReportResult<List<Report>>.success(reports);
  }

  @override
  Stream<List<Report>> watchReports() => const Stream<List<Report>>.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      super.noSuchMethod(invocation);
}

Report _report({
  required String ticketCode,
  required ReportStatus status,
  ReportCategory category = ReportCategory.perundungan,
  DateTime? createdAt,
}) {
  return Report(
    id: 'id-$ticketCode',
    ticketCode: ticketCode,
    title: 'Laporan $ticketCode',
    description: 'Kronologi kejadian.',
    category: category,
    isStudentAnonymous: true,
    status: status,
    createdAt: createdAt ?? DateTime(2025, 11, 12, 9, 15),
    studentName: 'Anonymous Student',
  );
}

void main() {
  final List<Report> sample = <Report>[
    _report(ticketCode: 'RA-7K4Q-92XM', status: ReportStatus.open),
    _report(
      ticketCode: 'RA-3M8P-71QD',
      status: ReportStatus.inProgress,
      category: ReportCategory.cyberbullying,
    ),
    _report(
      ticketCode: 'RA-8TN3-5RCX',
      status: ReportStatus.resolved,
      createdAt: DateTime(2025, 10, 9, 20, 5),
    ),
  ];

  group('TeacherReportListController (G3)', () {
    test('memuat seluruh laporan dari repository', () async {
      final _FakeReportRepository repository = _FakeReportRepository(
        reports: sample,
      );
      final TeacherReportListController controller =
          TeacherReportListController(repository);

      await controller.start();

      expect(controller.isLoading, isFalse);
      expect(controller.totalCount, 3);
      expect(controller.reports.length, 3);
    });

    test('gagal memuat menampilkan pesan error', () async {
      final _FakeReportRepository repository = _FakeReportRepository(fails: true);
      final TeacherReportListController controller =
          TeacherReportListController(repository);

      await controller.start();

      expect(controller.errorMessage, isNotNull);
      expect(controller.reports, isEmpty);
    });

    test('filter status membatasi daftar', () async {
      final _FakeReportRepository repository = _FakeReportRepository(
        reports: sample,
      );
      final TeacherReportListController controller =
          TeacherReportListController(repository);
      await controller.start();

      controller.setFilter(TeacherReportFilter.baru);
      expect(controller.reports.length, 1);
      expect(controller.reports.first.ticketCode, 'RA-7K4Q-92XM');

      controller.setFilter(TeacherReportFilter.diproses);
      expect(controller.reports.length, 1);
      expect(controller.reports.first.status, ReportStatus.inProgress);

      controller.setFilter(TeacherReportFilter.selesai);
      expect(controller.reports.length, 1);

      controller.setFilter(TeacherReportFilter.semua);
      expect(controller.reports.length, 3);
    });

    test('pencarian kode tiket memfilter daftar', () async {
      final _FakeReportRepository repository = _FakeReportRepository(
        reports: sample,
      );
      final TeacherReportListController controller =
          TeacherReportListController(repository);
      await controller.start();

      controller.setQuery('ra-3m8p');
      expect(controller.reports.length, 1);
      expect(controller.reports.first.ticketCode, 'RA-3M8P-71QD');

      controller.setQuery('RA-XXXX-XXXX');
      expect(controller.reports, isEmpty);
    });

    test('filter jenis kejadian dan rentang tanggal diterapkan', () async {
      final _FakeReportRepository repository = _FakeReportRepository(
        reports: sample,
      );
      final TeacherReportListController controller =
          TeacherReportListController(repository);
      await controller.start();

      controller.applyAdvancedFilter(
        category: TeacherReportCategoryFilter.cyber,
      );
      expect(controller.reports.length, 1);
      expect(controller.hasAdvancedFilter, isTrue);

      controller.resetAdvancedFilter();
      expect(controller.hasAdvancedFilter, isFalse);

      controller.applyAdvancedFilter(
        from: DateTime(2025, 11, 1),
        to: DateTime(2025, 11, 30),
      );
      expect(controller.reports.length, 2);
    });
  });
}
