import 'package:antibully_app/app/router/app_routes.dart';
import 'package:antibully_app/shared/widgets/bottom_nav.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('student tab navigation keeps the previous page on back', (
    WidgetTester tester,
  ) async {
    final GoRouter router = GoRouter(
      initialLocation: AppRoutes.student,
      routes: <RouteBase>[
        GoRoute(
          path: AppRoutes.student,
          builder: (BuildContext context, GoRouterState state) => Scaffold(
            body: const Text('Beranda siswa'),
            bottomNavigationBar: const AppBottomNav(currentIndex: 0),
          ),
        ),
        GoRoute(
          path: AppRoutes.studentReportList,
          builder: (BuildContext context, GoRouterState state) =>
              const Scaffold(body: Text('Daftar laporan siswa')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('Beranda siswa'), findsOneWidget);

    await tester.tap(find.text('Laporan'));
    await tester.pumpAndSettle();
    expect(find.text('Daftar laporan siswa'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Beranda siswa'), findsOneWidget);
  });
}
