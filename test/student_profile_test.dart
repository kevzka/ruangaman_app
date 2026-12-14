import 'package:antibully_app/app/di/auth_scope.dart';
import 'package:antibully_app/features/auth/domain/entities/auth_account.dart';
import 'package:antibully_app/features/auth/domain/user_role.dart';
import 'package:antibully_app/features/auth/presentation/state/auth_controller.dart';
import 'package:antibully_app/features/student/presentation/pages/student_profile_page.dart';
import 'package:antibully_app/features/student/presentation/state/student_profile_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_auth_repository.dart';

AuthAccount buildAccount({String name = 'Rina Safitri', String? nis}) {
  return AuthAccount(
    id: 'u1',
    email: 'hp08123456789@sma-1.sch.id',
    fullName: name,
    role: UserRole.student,
    phone: '08123456789',
    nis: nis,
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
    child: const MaterialApp(home: StudentProfilePage()),
  );
}

void main() {
  testWidgets('menampilkan data profil sesuai desain Figma', (
    WidgetTester tester,
  ) async {
    // Layar diperbesar agar seluruh isi halaman terbangun tanpa scroll.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final AuthController controller = await buildController(
      buildAccount(nis: '2210'),
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildApp(controller));
    await tester.pumpAndSettle();

    // "Profil" muncul dua kali: judul header dan item bottom nav.
    expect(find.text('Profil'), findsNWidgets(2));
    expect(find.text('Siswa'), findsOneWidget);
    expect(find.text('Rina Safitri'), findsOneWidget);
    expect(find.text('Siswa - NIS 2210'), findsOneWidget);
    expect(find.text('RS'), findsOneWidget);

    expect(find.text('Status Akun'), findsOneWidget);
    expect(find.text('Aktif'), findsOneWidget);
    expect(find.text('Mode Anonim'), findsOneWidget);
    expect(find.text('Notifikasi'), findsOneWidget);
    expect(find.text('Bahasa'), findsOneWidget);
    expect(find.text('Indonesia'), findsOneWidget);
    expect(find.text('Bantuan'), findsOneWidget);
    expect(find.text('Tentang RuangAman'), findsOneWidget);
    expect(find.text('Keluar Akun'), findsOneWidget);
  });

  testWidgets('halaman profil memakai bottom nav dengan tab Profil aktif', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final AuthController controller = await buildController(buildAccount());
    addTearDown(controller.dispose);

    await tester.pumpWidget(buildApp(controller));
    await tester.pumpAndSettle();

    // Empat item bottom nav: Beranda, Laporan, Chat, Profil.
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Laporan'), findsOneWidget);
    expect(find.text('Chat'), findsOneWidget);
    expect(find.text('Profil'), findsNWidgets(2));
  });

  test('toggle mode anonim dan notifikasi mengikuti prototype', () {
    final StudentProfileController controller = StudentProfileController();
    addTearDown(controller.dispose);

    // Mode anonim aktif, notifikasi nonaktif sesuai desain.
    expect(controller.anonymousMode, isTrue);
    expect(controller.notificationsEnabled, isFalse);

    controller.setAnonymousMode(false);
    controller.setNotificationsEnabled(true);
    expect(controller.anonymousMode, isFalse);
    expect(controller.notificationsEnabled, isTrue);
  });
}
