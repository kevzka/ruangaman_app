import 'package:antibully_app/features/reports/domain/entities/report.dart';
import 'package:antibully_app/features/reports/presentation/state/chat_room_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_report_repository.dart';

void main() {
  test('pesan optimistic tampil sebelum server mengonfirmasi', () async {
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[
        Report(
          id: 'r1',
          ticketCode: 'RA-0000-0001',
          title: 'Laporan',
          description: ' Cerita.',
          category: ReportCategory.perundungan,
          isStudentAnonymous: true,
          status: ReportStatus.open,
          createdAt: DateTime.now(),
          studentName: 'Siswa Anonim',
        ),
      ],
      sendDelay: const Duration(milliseconds: 200),
    );

    final ChatRoomController controller = ChatRoomController(repository);
    await controller.start(ticketCode: 'RA-0000-0001');

    final Future<bool> sending = controller.send('Halo guru');
    await Future<void>.delayed(const Duration(milliseconds: 20));

    // Pesan sudah tampil di layar walau server belum mengonfirmasi.
    expect(controller.messages.length, 1);
    expect(controller.messages.first.content, 'Halo guru');
    expect(
      controller.messages.first.deliveryStatus,
      MessageDeliveryStatus.sending,
    );
    expect(controller.isSending, isTrue);

    await sending;

    // Setelah server mengonfirmasi, ikon berubah menjadi single check.
    expect(controller.messages.length, 1);
    expect(controller.messages.first.deliveryStatus, MessageDeliveryStatus.sent);
    expect(controller.isSending, isFalse);

    controller.dispose();
  });

  test('pesan gagal tetap tampil dengan status failed', () async {
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[
        Report(
          id: 'r1',
          ticketCode: 'RA-0000-0001',
          title: 'Laporan',
          description: 'Cerita.',
          category: ReportCategory.perundungan,
          isStudentAnonymous: true,
          status: ReportStatus.open,
          createdAt: DateTime.now(),
          studentName: 'Siswa Anonim',
        ),
      ],
      failOnSend: true,
    );

    final ChatRoomController controller = ChatRoomController(repository);
    await controller.start(ticketCode: 'RA-0000-0001');

    final bool sent = await controller.send('Halo guru');

    expect(sent, isFalse);
    expect(controller.messages.length, 1);
    expect(
      controller.messages.first.deliveryStatus,
      MessageDeliveryStatus.failed,
    );

    controller.dispose();
  });
}
