import 'package:antibully_app/app/di/report_scope.dart';
import 'package:antibully_app/features/reports/domain/entities/report.dart';
import 'package:antibully_app/features/teacher/presentation/pages/teacher_chat_room_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_report_repository.dart';

void main() {
  testWidgets('gagal memuat pesan ditampilkan dan bisa dicoba ulang', (
    WidgetTester tester,
  ) async {
    final FakeReportRepository repository = FakeReportRepository(
      reports: <Report>[
        Report(
          id: 'r1',
          ticketCode: 'RA-0000-0001',
          title: 'Laporan',
          description: 'Kronologi',
          category: ReportCategory.perundungan,
          isStudentAnonymous: true,
          status: ReportStatus.open,
          origin: ReportOrigin.chat,
          createdAt: DateTime.now(),
        ),
      ],
      failOnLoadMessages: true,
    );

    await tester.pumpWidget(
      ReportScope(
        repository: repository,
        child: const MaterialApp(
          home: TeacherChatRoomPage(ticketCode: 'RA-0000-0001'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Gagal memuat pesan: Gagal memuat pesan percakapan.'),
      findsOneWidget,
    );
    expect(find.text('Belum ada pesan pada percakapan ini.'), findsNothing);

    repository.failOnLoadMessages = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Gagal memuat pesan percakapan.'), findsNothing);
    expect(find.text('Belum ada pesan pada percakapan ini.'), findsOneWidget);
  });
}
