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
    expect(find.text('Nomor HP'), findsOneWidget);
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

    expect(find.text('Kamu tidak sendirian.'), findsOneWidget);
    expect(find.text('Lapor Kejadian'), findsOneWidget);
    expect(find.text('Chat dengan Guru'), findsOneWidget);
    expect(find.text('Cek Status Tiket'), findsOneWidget);
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Laporan'), findsOneWidget);
    expect(find.text('Chat'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);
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

    expect(find.text('Selamat pagi, Andi Prasetyo'), findsOneWidget);
    expect(find.text('Perlu ditindaklanjuti'), findsOneWidget);
    expect(find.text('Pesan belum dibaca'), findsOneWidget);
  });

  testWidgets('login gagal menampilkan pesan error dari server', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(await buildTestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, '08123456789'),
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
      find.widgetWithText(TextField, '08123456789'),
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
    expect(find.text('Selamat pagi, Andi Prasetyo'), findsOneWidget);
  });

  testWidgets('beranda siswa bisa membuka halaman masuk chat S5', (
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

    await tester.tap(find.text('Chat dengan Guru'));
    await tester.pumpAndSettle();

    expect(find.text('Masuk Chat'), findsOneWidget);
    expect(find.text('Pakai kode tiket yang sudah ada'), findsOneWidget);
    expect(find.text('Kode tiket'), findsOneWidget);
    expect(find.text('Lanjut'), findsOneWidget);
    expect(find.text('Mulai chat baru secara anonim'), findsOneWidget);
    expect(find.text('Mulai Chat Baru'), findsOneWidget);
    expect(find.text('Lupa kode tiket?'), findsOneWidget);
  });

  testWidgets('S5 membuka ruang chat S6 dengan kode tiket', (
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

    await tester.tap(find.text('Chat dengan Guru'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mulai Chat Baru'));
    await tester.pumpAndSettle();

    expect(find.text('Guru'), findsOneWidget);
    expect(find.text('RA-3M8P-7JQD'), findsOneWidget);
    expect(find.text('Baru'), findsOneWidget);
    expect(find.text('Mulai cerita di sini'), findsOneWidget);
    expect(find.text('Bantuan sekarang'), findsOneWidget);
    expect(find.text('Tulis pesanmu di sini...'), findsOneWidget);
  });

  testWidgets('ruang chat S6 menampilkan pesan guru dan siswa', (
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

    await tester.tap(find.text('Chat dengan Guru'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mulai Chat Baru'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Aku mau cerita dulu'));
    await tester.pumpAndSettle();

    expect(find.text('Aku mau cerita dulu'), findsWidgets);
    expect(find.text('Mulai cerita di sini'), findsNothing);
  });
  testWidgets('ruang chat guru G6 menampilkan header, status, dan pesan', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      await buildTestApp(
        account: const AuthAccount(
          id: 'u2',
          email: 'guru.andi@sma-1.sch.id',
          fullName: 'Andi Prasetyo, S.Pd.',
          role: UserRole.teacher,
          phone: '081234567894',
        ),
      ),
    );
    await tester.pumpAndSettle();

    final Finder row = find.text('Terima kasih Bu, boleh saya cerita lagi?');
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();

    expect(find.text('Siswa anonim'), findsOneWidget);
    expect(find.text('Diproses'), findsOneWidget);
    expect(find.text('Status laporan diubah menjadi Diproses.'), findsOneWidget);
    expect(find.text('Terima kasih'), findsOneWidget);
    expect(find.text('Tulis pesanmu di sini...'), findsOneWidget);
  });
}