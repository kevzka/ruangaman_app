import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';
import '../features/auth/presentation/state/auth_controller.dart';
import '../features/reports/domain/repositories/report_repository.dart';
import 'di/auth_scope.dart';
import 'di/report_scope.dart';
import 'router/app_router.dart';

/// Root widget aplikasi.
class AntiBullyApp extends StatefulWidget {
  const AntiBullyApp({
    super.key,
    required this.authController,
    this.reportRepository,
  });

  final AuthController authController;

  /// Repository laporan. Bila null, repository Supabase standar yang dipakai.
  /// Parameter ini memudahkan penyuntikan repository palsu pada unit test.
  final ReportRepository? reportRepository;

  @override
  State<AntiBullyApp> createState() => _AntiBullyAppState();
}

class _AntiBullyAppState extends State<AntiBullyApp> {
  late final GoRouter _router = buildAppRouter(widget.authController);
  late final ReportRepository _reportRepository =
      widget.reportRepository ?? createDefaultReportRepository();

  @override
  Widget build(BuildContext context) {
    return AuthScope(
      controller: widget.authController,
      child: ReportScope(
        repository: _reportRepository,
        child: MaterialApp.router(
          title: 'antiBully app',
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(),
          routerConfig: _router,
        ),
      ),
    );
  }
}
