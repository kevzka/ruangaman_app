import 'package:antibully_app/app/app.dart';
import 'package:antibully_app/features/auth/domain/entities/auth_account.dart';
import 'package:antibully_app/features/auth/domain/user_role.dart';
import 'package:antibully_app/features/auth/presentation/state/auth_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_auth_repository.dart';

/// Membangun aplikasi dengan router sungguhan dan repository palsu.
/// Sesi sudah dipulihkan sebelum widget dirender.
Future<Widget> buildTestApp({
  AuthAccount? account,
  FakeAuthRepository? repository,
}) async {
  final FakeAuthRepository repo =
      repository ?? FakeAuthRepository(account: account);
  final AuthController authController = AuthController(repo);
  await authController.bootstrap();
  return AntiBullyApp(authController: authController);
}

void main() {
  testWidgets('halaman pilih peran menampilkan dua opsi peran', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(await buildTestApp());
    await tester.pumpAndSettle();

    expect(find.text('RuangAman'), findsOneWidget);
    expect(find.text('Tempat aman untuk bercerita'), findsOneWidget);
    expect(find.text('Saya Siswa'), findsOneWidget);
    expect(find.text('Saya Guru'), findsOneWidget);
  });

  testWidgets('pilih peran lalu lanjut menuju halaman login', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(await buildTestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Saya Guru'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();

    expect(find.text('Portal Guru'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
  });

  testWidgets('halaman login menampilkan field identitas dan kata sandi', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(await buildTestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();

    expect(find.text('Portal Siswa'), findsOneWidget);
    expect(find.text('Email sekolah atau nomor HP'), findsOneWidget);
    expect(find.text('Kata sandi'), findsOneWidget);
  });

  testWidgets('halaman register siswa hanya meminta nama, nomor HP, sandi', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(await buildTestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Belum punya akun? Daftar'));
    await tester.pumpAndSettle();

    expect(find.text('Daftar sebagai Siswa'), findsOneWidget);
    expect(find.text('Nama siswa'), findsOneWidget);
    expect(find.text('Nomor HP'), findsOneWidget);
    expect(find.text('Kata sandi'), findsOneWidget);
    expect(find.text('Daftar'), findsOneWidget);

    // Field yang dipindahkan ke halaman Profil tidak boleh muncul.
    expect(find.text('Email sekolah'), findsNothing);
    expect(find.text('NIS'), findsNothing);
  });

  testWidgets('halaman register guru hanya meminta nama, nomor HP, sandi', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(await buildTestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Saya Guru'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Belum punya akun? Daftar'));
    await tester.pumpAndSettle();

    expect(find.text('Daftar sebagai Guru'), findsOneWidget);
    expect(find.text('Nama guru'), findsOneWidget);
    expect(find.text('Nomor HP'), findsOneWidget);
    expect(find.text('Kata sandi'), findsOneWidget);

    expect(find.text('NIS'), findsNothing);
    expect(find.text('Email sekolah'), findsNothing);
  });

  testWidgets('register menolak nomor HP yang tidak valid', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(await buildTestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Belum punya akun? Daftar'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Contoh: Budi Santoso'),
      'Budi Santoso',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Contoh: 08123456789'),
      '123',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Minimal 8 karakter'),
      'Rahasia123',
    );
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();

    expect(
      find.text('Masukkan nomor HP yang valid, contoh: 08123456789.'),
      findsOneWidget,
    );
  });

  testWidgets('akun dummy siswa mengarahkan ke halaman dummy siswa', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      await buildTestApp(
        account: const AuthAccount(
          id: 'u1',
          email: 'siswa.budi@sma-1.sch.id',
          fullName: 'Budi Santoso',
          role: UserRole.student,
          phone: '08123456789',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Beranda Siswa'), findsOneWidget);
    expect(find.text('Halo, Budi Santoso!'), findsOneWidget);
    expect(find.textContaining('08123456789'), findsOneWidget);
  });

  testWidgets('akun dummy guru mengarahkan ke halaman dummy guru', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      await buildTestApp(
        account: const AuthAccount(
          id: 'u2',
          email: 'guru.andi@sma-1.sch.id',
          fullName: 'Andi Prasetyo, S.Pd.',
          role: UserRole.teacher,
          phone: '08123456790',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Beranda Guru BK'), findsOneWidget);
    expect(find.text('Halo, Andi Prasetyo, S.Pd.!'), findsOneWidget);
  });

  testWidgets('login gagal menampilkan pesan error dari server', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(await buildTestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'nama@sekolah.sch.id atau 08123456789'),
      'siswa.budi@sma-1.sch.id',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Minimal 8 karakter'),
      'RuangAman123',
    );
    await tester.ensureVisible(find.text('Masuk'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(
      find.text('Email/nomor HP atau kata sandi salah.'),
      findsOneWidget,
    );
  });

  testWidgets('login berhasil mengarahkan ke halaman sesuai role', (
    WidgetTester tester,
  ) async {
    final FakeAuthRepository repository = FakeAuthRepository(
      signInAccount: const AuthAccount(
        id: 'u2',
        email: 'guru.andi@sma-1.sch.id',
        fullName: 'Andi Prasetyo, S.Pd.',
        role: UserRole.teacher,
      ),
    );
    await tester.pumpWidget(await buildTestApp(repository: repository));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'nama@sekolah.sch.id atau 08123456789'),
      'guru.andi@sma-1.sch.id',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Minimal 8 karakter'),
      'RuangAman123',
    );
    await tester.ensureVisible(find.text('Masuk'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(repository.lastIdentifier, 'guru.andi@sma-1.sch.id');
    expect(find.text('Beranda Guru BK'), findsOneWidget);
  });
}
