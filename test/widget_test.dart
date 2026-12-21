import 'package:antibully_app/app/app.dart';
import 'package:antibully_app/features/auth/domain/entities/auth_account.dart';
import 'package:antibully_app/features/auth/domain/user_role.dart';
import 'package:antibully_app/features/auth/presentation/state/auth_controller.dart';
import 'package:antibully_app/features/reports/domain/entities/report.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_auth_repository.dart';
import 'helpers/fake_report_repository.dart';

/// Membangun aplikasi dengan router sungguhan dan repository palsu.
/// Sesi sudah dipulihkan sebelum widget dirender.
Future<Widget> buildTestApp({
  AuthAccount? account,
  FakeAuthRepository? repository,
  FakeReportRepository? reportRepository,
}) async {
  final FakeAuthRepository repo =
      repository ?? FakeAuthRepository(account: account);
  final AuthController authController = AuthController(repo);
  await authController.bootstrap();
  return AntiBullyApp(
    authController: authController,
    reportRepository: reportRepository ?? FakeReportRepository(),
  );
}

const AuthAccount studentBudi = AuthAccount(
  id: 'u1',
  email: 'siswa.budi@sma-1.sch.id',
  fullName: 'Budi Santoso',
  role: UserRole.student,
  phone: '08123456789',
);

const AuthAccount teacherAndi = AuthAccount(
  id: 'u2',
  email: 'guru.andi@sma-1.sch.id',
  fullName: 'Andi Prasetyo, S.Pd.',
  role: UserRole.teacher,
  phone: '08123456790',
);

Report buildReport({
  String id = 'r1',
  String ticketCode = 'RA-7K4Q-92XM',
  String title = 'Diganggu teman sekelas',
  ReportStatus status = ReportStatus.open,
}) {
  return Report(
    id: id,
    ticketCode: ticketCode,
    title: title,
    description: 'Cerita detail kejadian.',
    category: ReportCategory.perundungan,
    isStudentAnonymous: true,
    status: status,
    createdAt: DateTime.now(),
    studentName: 'Siswa Anonim',
  );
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
    await tester.pumpWidget(await buildTestApp(account: studentBudi));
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
    await tester.pumpWidget(await buildTestApp(account: teacherAndi));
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

    expect(find.text('Email/nomor HP atau kata sandi salah.'), findsOneWidget);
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
    await tester.pumpWidget(await buildTestApp(account: studentBudi));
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

  testWidgets('S5 membuka ruang chat baru tanpa bottom sheet formulir', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(await buildTestApp(account: studentBudi));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Chat dengan Guru'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mulai Chat Baru'));
    await tester.pumpAndSettle();

    // Formulir bottom sheet sudah dihapus.
    expect(find.text('Mulai laporan baru'), findsNothing);
    expect(find.text('Buat laporan'), findsNothing);

    // Langsung masuk ke ruang chat tanpa panel setup.
    expect(find.text('Mulai cerita di sini'), findsOneWidget);
    expect(find.text('Tulis pesanmu di sini...'), findsOneWidget);

    // Panel inline (topik, kategori, toggle anonim) sudah dihapus.
    expect(find.text('Topik (opsional)'), findsNothing);
    expect(find.text('Kirim secara anonim'), findsNothing);
  });

  testWidgets(
    'ruang chat baru membuat laporan di database saat pesan pertama dikirim',
    (WidgetTester tester) async {
      final FakeReportRepository reportRepository = FakeReportRepository(
        createdReport: buildReport(ticketCode: 'RA-ABCD-1234'),
      );
      await tester.pumpWidget(
        await buildTestApp(
          account: studentBudi,
          reportRepository: reportRepository,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Chat dengan Guru'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mulai Chat Baru'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Aku mau cerita dulu'));
      await tester.pumpAndSettle();

      expect(reportRepository.createdReportTitle, 'Aku mau cerita dulu');
      expect(reportRepository.lastMessageContent, 'Aku mau cerita dulu');
      expect(find.text('RA-ABCD-1234'), findsOneWidget);
      // Panel inline disembunyikan setelah laporan terbentuk.
      expect(find.text('Topik (opsional)'), findsNothing);
    },
  );

  testWidgets(
    'S5 memvalidasi kode tiket ke database sebelum membuka ruang chat',
    (WidgetTester tester) async {
      final FakeReportRepository reportRepository = FakeReportRepository(
        reports: <Report>[buildReport(ticketCode: 'RA-7K4Q-92XM')],
      );
      await tester.pumpWidget(
        await buildTestApp(
          account: studentBudi,
          reportRepository: reportRepository,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Chat dengan Guru'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'RA-7K4Q-92XM'),
        'RA-7K4Q-92XM',
      );
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();

      expect(reportRepository.lastTicketCode, 'RA-7K4Q-92XM');
      expect(find.text('Guru'), findsOneWidget);
      expect(find.text('Mulai cerita di sini'), findsOneWidget);
    },
  );

  testWidgets('S5 membedakan gangguan server saat memeriksa kode tiket', (
    WidgetTester tester,
  ) async {
    final FakeReportRepository reportRepository = FakeReportRepository(
      failOnFind: true,
    );
    await tester.pumpWidget(
      await buildTestApp(
        account: studentBudi,
        reportRepository: reportRepository,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Chat dengan Guru'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'RA-7K4Q-92XM'),
      'RA-XXXX-0000',
    );
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();

    expect(find.text('Gagal memeriksa kode tiket'), findsOneWidget);
  });

  testWidgets('ruang chat S6 memuat pesan dari database', (
    WidgetTester tester,
  ) async {
    final FakeReportRepository reportRepository = FakeReportRepository(
      reports: <Report>[buildReport()],
      messageList: <ReportMessage>[
        ReportMessage(
          id: 'm1',
          reportId: 'r1',
          content: 'Halo Bu, saya diganggu di kelas kemarin.',
          senderRole: ReportSenderRole.siswa,
          createdAt: DateTime.now(),
          senderName: 'Siswa Anonim',
        ),
        ReportMessage(
          id: 'm2',
          reportId: 'r1',
          content: 'Halo, terima kasih sudah menghubungi.',
          senderRole: ReportSenderRole.guru,
          createdAt: DateTime.now(),
          senderName: 'Andi Prasetyo',
        ),
      ],
    );
    await tester.pumpWidget(
      await buildTestApp(
        account: studentBudi,
        reportRepository: reportRepository,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Chat dengan Guru'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'RA-7K4Q-92XM'),
      'RA-7K4Q-92XM',
    );
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();

    expect(
      find.text('Halo Bu, saya diganggu di kelas kemarin.'),
      findsOneWidget,
    );
    expect(find.text('Halo, terima kasih sudah menghubungi.'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (Widget widget) =>
            widget is Text &&
            RegExp(r'^\d{2}:\d{2}$').hasMatch(widget.data ?? ''),
      ),
      findsNWidgets(2),
    );
    expect(find.text('Bantuan sekarang'), findsOneWidget);
    expect(find.text('Tulis pesanmu di sini...'), findsOneWidget);
  });

  testWidgets('ruang chat S6 mengirim pesan ke database', (
    WidgetTester tester,
  ) async {
    final FakeReportRepository reportRepository = FakeReportRepository(
      reports: <Report>[buildReport()],
    );
    await tester.pumpWidget(
      await buildTestApp(
        account: studentBudi,
        reportRepository: reportRepository,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Chat dengan Guru'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'RA-7K4Q-92XM'),
      'RA-7K4Q-92XM',
    );
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Aku mau cerita dulu'));
    await tester.pumpAndSettle();

    expect(reportRepository.lastMessageContent, 'Aku mau cerita dulu');
    expect(find.text('Aku mau cerita dulu'), findsWidgets);
  });

  testWidgets('ruang chat guru G6 menampilkan header, status, dan pesan', (
    WidgetTester tester,
  ) async {
    final Report report = Report(
      id: 'r-g6',
      ticketCode: 'RA-0000-0009',
      title: 'Laporan r-g6',
      description: 'Cerita singkat.',
      category: ReportCategory.perundungan,
      isStudentAnonymous: true,
      status: ReportStatus.open,
      isClaimed: true,
      origin: ReportOrigin.chat,
      createdAt: DateTime.now(),
      studentName: 'Siswa Anonim',
    );
    final FakeReportRepository reportRepository = FakeReportRepository(
      reports: <Report>[report],
      messageList: <ReportMessage>[
        ReportMessage(
          id: 'm-g6-1',
          reportId: 'r-g6',
          content: 'Halo Bu, saya diganggu di kelas kemarin.',
          senderRole: ReportSenderRole.siswa,
          createdAt: DateTime.now(),
          senderName: 'Siswa Anonim',
        ),
      ],
    );

    await tester.pumpWidget(
      await buildTestApp(
        account: teacherAndi,
        reportRepository: reportRepository,
      ),
    );
    await tester.pumpAndSettle();

    final Finder row = find.text('RA-0000-0009');
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();

    // Data diambil dari view bermasking, bukan data contoh.
    expect(find.text('RA-0000-0009'), findsOneWidget);
    expect(find.text('Siswa Anonim'), findsWidgets);
    expect(find.text('Diproses'), findsOneWidget);
    expect(
      find.text('Halo Bu, saya diganggu di kelas kemarin.'),
      findsOneWidget,
    );
    expect(find.text('Terima kasih'), findsOneWidget);
    expect(find.text('Tulis pesanmu di sini...'), findsOneWidget);
  });
}
