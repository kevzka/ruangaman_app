import 'package:antibully_app/app/di/auth_scope.dart';
import 'package:antibully_app/features/auth/domain/entities/auth_account.dart';
import 'package:antibully_app/features/auth/domain/user_role.dart';
import 'package:antibully_app/features/auth/presentation/state/auth_controller.dart';
import 'package:antibully_app/features/teacher/presentation/pages/teacher_profile_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_auth_repository.dart';

AuthAccount buildTeacherAccount({String name = 'Rina Hartati, S.Pd.'}) {
  return AuthAccount(
    id: 't1',
    email: 'hp08123456789@sma-1.sch.id',
    fullName: name,
    role: UserRole.teacher,
    phone: '08123456789',
  );
}

Future<AuthController> buildController(AuthAccount account) async {
  final AuthController controller = AuthController(
    FakeAuthRepository(account: account),
  );
  await controller.bootstrap();
  return controller;
}

Widget buildApp(AuthController controller) {
  return AuthScope(
    controller: controller,
    child: const MaterialApp(home: TeacherProfilePage()),
  );
}

void main() {
  testWidgets('menampilkan profil guru sesuai desain Figma G7', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final AuthController controller = await buildController(buildTeacherAccount());
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildApp(controller));
    await tester.pumpAndSettle();

    // "Profil" muncul dua kali: judul header dan item bottom nav.
    expect(find.text('Profil'), findsNWidgets(2));
    expect(find.text('Rina Hartati, S.Pd.'), findsOneWidget);
    expect(find.text('RH'), findsOneWidget);
    expect(find.text('SMP Nusantara 01'), findsOneWidget);

    // Tiga baris menu dalam satu kartu.
    expect(find.text('Notifikasi laporan'), findsOneWidget);
    expect(find.text('Keamanan akun'), findsOneWidget);
    expect(find.text('Bantuan & panduan'), findsOneWidget);

    // CTA keluar.
    expect(find.text('Keluar Akun'), findsOneWidget);
  });

  testWidgets('bottom nav guru memakai preset Pesan dan tab Profil aktif', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final AuthController controller = await buildController(buildTeacherAccount());
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildApp(controller));
    await tester.pumpAndSettle();

    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Laporan'), findsOneWidget);
    expect(find.text('Pesan'), findsOneWidget);
    expect(find.text('Profil'), findsNWidgets(2));
  });
}
