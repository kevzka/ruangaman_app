// Smoke test end-to-end indikator mengetik (typing indicator) dengan dua
// sesi login nyata (siswa + guru) terhadap Supabase nyata.
//
// Menguji:
//  1. Login nyata 3 akun: siswa, guru pakep1, guru pakep2 (klien terpisah).
//  2. Siswa membuat laporan jalur chat (origin='chat', belum diklaim).
//  3. Siswa & guru saling menerima event broadcast `typing` pada topic
//     privat `report-chat-typing:<report_id>` memakai ChatTypingSession
//     yang sama dengan UI (openTypingSession).
//  4. Non-peserta (guru lain pada laporan yang sudah diklaim guru lain)
//     TIDAK boleh subscribe ke topic privat tersebut.
//  5. Kontrol: guru yang sama tetap boleh subscribe topic laporan yang
//     belum diklaim (sesuai policy).
//  6. Bubble tidak tertinggal: pengirim terputus tanpa kirim is_typing=false,
//     fallback timer penerima harus mengembalikan status mengetik ke false.
//  7. Cleanup laporan probe.
//
// Jalankan: flutter test tool/real_typing_smoke_test.dart
//
// ignore_for_file: avoid_print
import 'dart:async';

import 'package:antibully_app/features/reports/data/repositories/supabase_report_repository.dart';
import 'package:antibully_app/features/reports/domain/entities/report.dart';
import 'package:antibully_app/features/reports/domain/repositories/report_repository.dart';
import 'package:antibully_app/features/reports/presentation/state/chat_typing_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const String supabaseUrl = 'https://jequgiqgsuolzencmqfy.supabase.co';
const String anonKey = 'sb_publishable_YFW9Uv3K_itbVx3vYWnwEg_mI4avdLX';
const String password = 'RuangAman123';

// Email sintetis dari nomor HP akun uji (hp<nomor>@sma-1.sch.id).
const String studentEmail = 'hp085252756457@sma-1.sch.id'; // kevin
const String teacher1Email = 'hp08123456789@sma-1.sch.id'; // pakep1
const String teacher2Email = 'hp08987654321@sma-1.sch.id'; // pakep2

/// Merekam seluruh event typing yang diterima satu sesi.
class TypingRecorder {
  TypingRecorder(this.session) {
    _sub = session.otherIsTyping.listen(
      received.add,
      onError: (Object e) => errors.add(e.toString()),
      cancelOnError: false,
    );
  }

  final ChatTypingSession session;
  final List<bool> received = <bool>[];
  final List<String> errors = <String>[];
  late final StreamSubscription<bool> _sub;

  Future<void> waitNext(bool expected, Duration timeout) async {
    final Stopwatch sw = Stopwatch()..start();
    while (sw.elapsed < timeout) {
      if (errors.isNotEmpty) {
        throw StateError('error stream typing: ${errors.first}');
      }
      if (received.contains(expected)) {
        received.remove(expected);
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    throw TimeoutException(
      'tidak menerima is_typing=$expected dalam $timeout; diterima: $received',
    );
  }

  Future<void> close() async {
    await _sub.cancel();
    await session.close();
  }
}

Future<void> signIn(SupabaseClient client, String email) async {
  final AuthResponse response = await client.auth.signInWithPassword(
    email: email,
    password: password,
  );
  if (response.user == null) {
    throw StateError('login gagal untuk $email');
  }
}

Future<Report> createProbeReport(
  SupabaseReportRepository repo,
  String title,
) async {
  final ReportResult<Report> created = await repo.createReport(
    title: title,
    description: 'Uji indikator mengetik dua sesi nyata',
    category: ReportCategory.perundungan,
    isAnonymous: true,
    origin: ReportOrigin.chat,
  );
  expect(created.isSuccess, isTrue, reason: 'createReport gagal');
  return created.data!;
}

void main() {
  test(
    'typing indicator siswa<->guru di Supabase nyata',
    () async {
      final SupabaseClient studentClient = SupabaseClient(supabaseUrl, anonKey);
      final SupabaseClient teacher1Client = SupabaseClient(supabaseUrl, anonKey);
      final SupabaseClient teacher2Client = SupabaseClient(supabaseUrl, anonKey);

      ChatTypingSession? studentSession;
      ChatTypingSession? teacher1Session;
      TypingRecorder? studentRecorder;
      TypingRecorder? teacher1Recorder;
      final List<String> probeReportIds = <String>[];

      try {
        // 1. login nyata tiga sesi
        await signIn(studentClient, studentEmail);
        print('login siswa: OK');
        await signIn(teacher1Client, teacher1Email);
        print('login guru pakep1: OK');
        await signIn(teacher2Client, teacher2Email);
        print('login guru pakep2: OK');

        final SupabaseReportRepository studentRepo =
            SupabaseReportRepository(client: studentClient);
        final SupabaseReportRepository teacher1Repo =
            SupabaseReportRepository(client: teacher1Client);

        // 2. siswa membuat laporan jalur chat (belum diklaim)
        final Report probe = await createProbeReport(
          studentRepo,
          'Smoke typing indicator',
        );
        probeReportIds.add(probe.id);
        print('createReport: OK ${probe.ticketCode}');

        // 3. dua sesi membuka kanal typing privat yang sama
        studentSession = studentRepo.openTypingSession(
          reportId: probe.id,
          senderRole: ReportSenderRole.siswa,
        );
        studentRecorder = TypingRecorder(studentSession);
        teacher1Session = teacher1Repo.openTypingSession(
          reportId: probe.id,
          senderRole: ReportSenderRole.guru,
        );
        teacher1Recorder = TypingRecorder(teacher1Session);
        // beri waktu koneksi realtime + otorisasi kanal privat
        await Future<void>.delayed(const Duration(seconds: 3));

        // 4. siswa mengetik -> guru melihat
        await studentSession.setTyping(true);
        await teacher1Recorder.waitNext(true, const Duration(seconds: 8));
        print('siswa mengetik -> guru menerima is_typing=true: OK');
        await studentSession.setTyping(false);
        await teacher1Recorder.waitNext(false, const Duration(seconds: 8));
        print('siswa berhenti mengetik -> guru menerima is_typing=false: OK');

        // 5. guru mengetik -> siswa melihat
        await teacher1Session.setTyping(true);
        await studentRecorder.waitNext(true, const Duration(seconds: 8));
        print('guru mengetik -> siswa menerima is_typing=true: OK');
        await teacher1Session.setTyping(false);
        await studentRecorder.waitNext(false, const Duration(seconds: 8));
        print('guru berhenti mengetik -> siswa menerima is_typing=false: OK');

        // 6. non-peserta: guru2 terhadap laporan yang SUDAH diklaim guru lain.
        //    Target negatif diambil dari sesi guru1 (pakep1): guru assigned
        //    melihat assigned_teacher_id-nya sendiri, jadi id laporan yang
        //    diklaim pakep1 pasti BUKAN laporan guru2 (pakep2).
        final String teacher1Uid = teacher1Client.auth.currentUser!.id;
        final List<Map<String, dynamic>> claimedByTeacher1 =
            await teacher1Client
                .from('reports_masked')
                .select('id')
                .eq('is_claimed', true)
                .eq('assigned_teacher_id', teacher1Uid)
                .limit(5);
        final List<String> claimedIds = claimedByTeacher1
            .map((Map<String, dynamic> row) => '${row['id']}')
            .where((String id) => id != probe.id)
            .toList();
        expect(claimedIds, isNotEmpty,
            reason:
                'butuh minimal satu laporan terklaim pakep1 untuk uji non-peserta');
        final String deniedTopicReportId = claimedIds.first;

        final RealtimeChannel deniedChannel = teacher2Client.channel(
          'report-chat-typing:$deniedTopicReportId',
          opts: const RealtimeChannelConfig(private: true),
        );
        final Completer<RealtimeSubscribeStatus> deniedStatus =
            Completer<RealtimeSubscribeStatus>();
        deniedChannel.subscribe((
          RealtimeSubscribeStatus status,
          Object? error,
        ) {
          if (!deniedStatus.isCompleted) {
            deniedStatus.complete(status);
          }
        });
        final RealtimeSubscribeStatus outcome = await deniedStatus.future
            .timeout(const Duration(seconds: 12), onTimeout: () {
          // Tidak pernah subscribed dalam 12 detik = otorisasi tidak lolos.
          return RealtimeSubscribeStatus.timedOut;
        });
        expect(
          outcome,
          isNot(RealtimeSubscribeStatus.subscribed),
          reason:
              'guru non-peserta tidak seharusnya bisa subscribe kanal privat '
              'laporan yang diklaim guru lain (status=$outcome)',
        );
        print(
            'guru non-peserta ditolak subscribe laporan terklaim: OK ($outcome)');
        await deniedChannel.unsubscribe();

        // 7. kontrol: guru yang sama BOLEH subscribe laporan belum diklaim.
        final RealtimeChannel allowedChannel = teacher2Client.channel(
          'report-chat-typing:${probe.id}',
          opts: const RealtimeChannelConfig(private: true),
        );
        final Completer<RealtimeSubscribeStatus> allowedStatus =
            Completer<RealtimeSubscribeStatus>();
        allowedChannel.subscribe((
          RealtimeSubscribeStatus status,
          Object? error,
        ) {
          if (!allowedStatus.isCompleted) {
            allowedStatus.complete(status);
          }
        });
        final RealtimeSubscribeStatus allowedOutcome = await allowedStatus.future
            .timeout(const Duration(seconds: 12), onTimeout: () {
          fail('guru tidak berhasil subscribe laporan belum diklaim dalam 12s');
        });
        expect(allowedOutcome, RealtimeSubscribeStatus.subscribed);
        print(
            'guru subscribe laporan belum diklaim (kontrol): OK ($allowedOutcome)');
        await allowedChannel.unsubscribe();

        // 8. bubble tidak tertinggal: pengirim terputus tanpa kirim
        //    is_typing=false; fallback timer penerima (5 detik) harus
        //    mengembalikan status ke tidak-mengetik.
        final Report probe2 = await createProbeReport(
          studentRepo,
          'Smoke typing disconnect',
        );
        probeReportIds.add(probe2.id);
        final ChatTypingController studentCtl = ChatTypingController(
          studentRepo,
          ReportSenderRole.siswa,
        );
        studentCtl.start(probe2.id);
        final ChatTypingSession teacher1Session2 = teacher1Repo
            .openTypingSession(
          reportId: probe2.id,
          senderRole: ReportSenderRole.guru,
        );
        await Future<void>.delayed(const Duration(seconds: 3));
        await teacher1Session2.setTyping(true);
        final Stopwatch sw = Stopwatch()..start();
        while (sw.elapsed < const Duration(seconds: 8) &&
            !studentCtl.isOtherTyping) {
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
        expect(studentCtl.isOtherTyping, isTrue,
            reason: 'guru mengetik harus membuat status siswa = mengetik');
        print('guru mengetik (laporan kedua) -> siswa mengetik: OK');

        // putus koneksi realtime guru TANPA mengirim is_typing=false
        await teacher1Client.realtime.disconnect();
        sw.reset();
        while (sw.elapsed < const Duration(seconds: 8) &&
            studentCtl.isOtherTyping) {
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
        expect(studentCtl.isOtherTyping, isFalse,
            reason: 'bubble tidak boleh tertinggal setelah pengirim terputus');
        print('pengirim terputus -> bubble hilang otomatis (fallback): OK');
        studentCtl.dispose();
        await teacher1Session2.close();

        // 9. cleanup: siswa menghapus laporan probe (masih open)
        for (final String id in probeReportIds) {
          await studentClient.from('reports').delete().eq('id', id);
          final List<Map<String, dynamic>> left = await studentClient
              .from('reports_masked')
              .select('id')
              .eq('id', id);
          expect(left, isEmpty, reason: 'laporan probe harus sudah terhapus');
        }
        print('cleanup laporan probe: OK (${probeReportIds.length} laporan)');
      } finally {
        try {
          await studentRecorder?.close();
        } catch (_) {}
        try {
          await teacher1Recorder?.close();
        } catch (_) {}
        for (final String id in probeReportIds) {
          // jaring pengaman: hapus lagi bila test gagal sebelum cleanup
          try {
            await studentClient.from('reports').delete().eq('id', id);
          } catch (_) {}
        }
        await studentClient.dispose();
        await teacher1Client.dispose();
        await teacher2Client.dispose();
      }
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
