import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../reports/domain/entities/report.dart';
import '../../../reports/domain/repositories/report_repository.dart';

/// Filter status yang tersedia pada daftar laporan guru (G3).
enum TeacherReportFilter {
  semua('Semua'),
  baru('Baru'),
  diproses('Diproses'),
  selesai('Selesai');

  const TeacherReportFilter(this.label);

  /// Label yang tampil pada chip filter.
  final String label;

  /// Status laporan yang dicakup filter ini.
  List<ReportStatus> get statuses {
    switch (this) {
      case TeacherReportFilter.semua:
        return <ReportStatus>[
          ReportStatus.open,
          ReportStatus.claimed,
          ReportStatus.inProgress,
          ReportStatus.resolved,
          ReportStatus.closed,
        ];
      case TeacherReportFilter.baru:
        return <ReportStatus>[ReportStatus.open];
      case TeacherReportFilter.diproses:
        return <ReportStatus>[ReportStatus.claimed, ReportStatus.inProgress];
      case TeacherReportFilter.selesai:
        return <ReportStatus>[ReportStatus.resolved, ReportStatus.closed];
    }
  }
}

/// Kelompok jenis kejadian pada bottom sheet filter (Figma `OVFILTER`).
///
/// Label mengikuti prototype: Fisik, Verbal, Sosial, Cyber, Lainnya.
enum TeacherReportCategoryFilter {
  fisik('Fisik'),
  verbal('Verbal'),
  sosial('Sosial'),
  cyber('Cyber'),
  lainnya('Lainnya');

  const TeacherReportCategoryFilter(this.label);

  final String label;

  /// Kategori database yang dicakup filter ini.
  List<ReportCategory> get categories {
    switch (this) {
      case TeacherReportCategoryFilter.fisik:
        return <ReportCategory>[ReportCategory.kekerasanFisik];
      case TeacherReportCategoryFilter.verbal:
        return <ReportCategory>[
          ReportCategory.kekerasanVerbal,
          ReportCategory.intimidasi,
        ];
      case TeacherReportCategoryFilter.sosial:
        return <ReportCategory>[
          ReportCategory.perundungan,
          ReportCategory.diskriminasi,
          ReportCategory.penindakan,
          ReportCategory.pencurian,
        ];
      case TeacherReportCategoryFilter.cyber:
        return <ReportCategory>[ReportCategory.cyberbullying];
      case TeacherReportCategoryFilter.lainnya:
        return <ReportCategory>[ReportCategory.lainnya];
    }
  }
}

/// Controller halaman "Laporan" guru (G3).
///
/// Sumber data: view bermasking `reports_masked` lewat
/// [ReportRepository.teacherReports] (antrean `open` + klaim guru ini),
/// plus subscription realtime `reports-live`.
///
/// Filter (status, jenis kejadian, rentang tanggal) dan pencarian kode
/// tiket dijalankan di sisi klien terhadap data yang sudah dimuat, sehingga
/// tidak memerlukan RPC tambahan.
class TeacherReportListController extends ChangeNotifier {
  TeacherReportListController(this._repository);

  final ReportRepository _repository;

  List<Report> _allReports = <Report>[];
  bool _isLoading = true;
  String? _errorMessage;

  String _query = '';
  TeacherReportFilter _filter = TeacherReportFilter.semua;
  TeacherReportCategoryFilter? _categoryFilter;
  DateTime? _fromDate;
  DateTime? _toDate;

  StreamSubscription<List<Report>>? _subscription;

  /// Semua laporan yang termuat (belum difilter).
  List<Report> get allReports => _allReports;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Kode tiket yang dicari guru.
  String get query => _query;

  /// Filter status aktif.
  TeacherReportFilter get filter => _filter;

  /// Filter jenis kejadian aktif (null = semua jenis).
  TeacherReportCategoryFilter? get categoryFilter => _categoryFilter;

  DateTime? get fromDate => _fromDate;
  DateTime? get toDate => _toDate;

  /// Jumlah laporan yang dimuat (mengikuti header Figma "N laporan masuk").
  int get totalCount => _allReports.length;

  /// Laporan setelah seluruh filter diterapkan.
  List<Report> get reports => _applyFilters(_allReports);

  /// Apakah ada filter tambahan selain status yang sedang aktif.
  bool get hasAdvancedFilter =>
      _categoryFilter != null || _fromDate != null || _toDate != null;

  /// Memuat data lalu mengaktifkan subscription realtime.
  Future<void> start() async {
    _isLoading = true;
    notifyListeners();
    await refresh();
    _isLoading = false;
    notifyListeners();

    _subscription ??= _repository.watchReports().listen(
      (List<Report> data) {
        _allReports = data;
        notifyListeners();
      },
      onError: (Object _) {
        // Kegagalan realtime tidak menghapus data terakhir yang tampil.
      },
    );
  }

  /// Muat ulang data dari server.
  Future<void> refresh() async {
    final ReportResult<List<Report>> result = await _repository.teacherReports();
    if (!result.isSuccess) {
      _errorMessage = result.errorMessage;
      notifyListeners();
      return;
    }
    _allReports = result.data ?? <Report>[];
    _errorMessage = null;
    notifyListeners();
  }

  /// Mengubah kata kunci pencarian kode tiket.
  void setQuery(String value) {
    _query = value.trim().toUpperCase();
    notifyListeners();
  }

  /// Mengubah filter status.
  void setFilter(TeacherReportFilter value) {
    _filter = value;
    notifyListeners();
  }

  /// Mengubah filter jenis kejadian (null = semua jenis).
  void setCategoryFilter(TeacherReportCategoryFilter? value) {
    _categoryFilter = value;
    notifyListeners();
  }

  /// Mengatur rentang tanggal (null = tanpa batas).
  void setDateRange({DateTime? from, DateTime? to}) {
    _fromDate = from;
    _toDate = to;
    notifyListeners();
  }

  /// Menerapkan filter yang dipilih pada bottom sheet.
  void applyAdvancedFilter({
    TeacherReportCategoryFilter? category,
    DateTime? from,
    DateTime? to,
  }) {
    _categoryFilter = category;
    _fromDate = from;
    _toDate = to;
    notifyListeners();
  }

  /// Menghapus semua filter tambahan.
  void resetAdvancedFilter() {
    _categoryFilter = null;
    _fromDate = null;
    _toDate = null;
    notifyListeners();
  }

  /// Menerapkan seluruh filter pada daftar laporan.
  List<Report> _applyFilters(List<Report> source) {
    final List<ReportStatus> allowedStatuses = _filter.statuses;
    final List<ReportCategory>? allowedCategories =
        _categoryFilter?.categories;

    return source.where((Report report) {
      if (!allowedStatuses.contains(report.status)) return false;

      if (allowedCategories != null &&
          !allowedCategories.contains(report.category)) {
        return false;
      }

      if (_query.isNotEmpty && !report.ticketCode.contains(_query)) {
        return false;
      }

      final DateTime created = report.createdAt.toLocal();
      if (_fromDate != null) {
        final DateTime from = DateTime(
          _fromDate!.year,
          _fromDate!.month,
          _fromDate!.day,
        );
        if (created.isBefore(from)) return false;
      }
      if (_toDate != null) {
        final DateTime to = DateTime(
          _toDate!.year,
          _toDate!.month,
          _toDate!.day,
          23,
          59,
          59,
        );
        if (created.isAfter(to)) return false;
      }

      return true;
    }).toList(growable: false);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
