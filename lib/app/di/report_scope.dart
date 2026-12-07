import 'package:flutter/widgets.dart';

import '../../features/reports/data/repositories/supabase_report_repository.dart';
import '../../features/reports/domain/repositories/report_repository.dart';

/// Menyediakan [ReportRepository] ke seluruh widget di bawahnya.
///
/// Repository dibuat sekali pada level aplikasi (memakai
/// `Supabase.instance.client`) sehingga hanya ada satu koneksi Realtime
/// yang dipakai bersama.
class ReportScope extends InheritedWidget {
  const ReportScope({
    super.key,
    required this.repository,
    required super.child,
  });

  final ReportRepository repository;

  static ReportScope of(BuildContext context) {
    final ReportScope? scope = context
        .dependOnInheritedWidgetOfExactType<ReportScope>();
    assert(scope != null, 'ReportScope tidak ditemukan pada context ini.');
    return scope!;
  }

  /// Versi tanpa dependensi (untuk event handler).
  static ReportScope read(BuildContext context) {
    final ReportScope? scope = context
        .getInheritedWidgetOfExactType<ReportScope>();
    assert(scope != null, 'ReportScope tidak ditemukan pada context ini.');
    return scope!;
  }

  @override
  bool updateShouldNotify(ReportScope oldWidget) =>
      repository != oldWidget.repository;
}

/// Membuat repository laporan standar (Supabase).
ReportRepository createDefaultReportRepository() => SupabaseReportRepository();
