import 'package:antibully_app/features/reports/domain/entities/report.dart';
import 'package:antibully_app/features/reports/presentation/state/chat_typing_controller.dart';
import 'package:antibully_app/shared/widgets/chat_room_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_report_repository.dart';

void main() {
  test(
    'broadcasts local typing state and receives the other participant',
    () async {
      final FakeReportRepository repository = FakeReportRepository();
      final ChatTypingController controller = ChatTypingController(
        repository,
        ReportSenderRole.siswa,
      );

      controller.start('r1');
      final FakeChatTypingSession session = repository.typingSessions.single;

      controller.onComposerChanged('Halo');
      await Future<void>.delayed(Duration.zero);
      expect(session.sentTypingStates, <bool>[true]);

      session.emitOtherTyping(true);
      expect(controller.isOtherTyping, isTrue);

      controller.onComposerChanged('');
      await Future<void>.delayed(Duration.zero);
      expect(session.sentTypingStates, <bool>[true, false]);

      session.emitOtherTyping(false);
      expect(controller.isOtherTyping, isFalse);

      controller.dispose();
    },
  );

  testWidgets('chat room displays the typing bubble', (
    WidgetTester tester,
  ) async {
    final ScrollController scrollController = ScrollController();
    final TextEditingController composerController = TextEditingController();

    await tester.pumpWidget(
      MaterialApp(
        home: ChatRoomView(
          header: const SizedBox.shrink(),
          scrollController: scrollController,
          messages: <ReportMessage>[
            ReportMessage(
              id: 'm1',
              reportId: 'r1',
              content: 'Halo',
              senderRole: ReportSenderRole.siswa,
              createdAt: DateTime.now(),
            ),
          ],
          isLoading: false,
          isNotFound: false,
          isTeacherView: false,
          emptyState: const SizedBox.shrink(),
          notFoundState: const SizedBox.shrink(),
          quickReplyLabels: const <String>[],
          onQuickReplySelected: (_) {},
          composerController: composerController,
          onComposerChanged: (_) {},
          onSend: () {},
          isOtherTyping: true,
        ),
      ),
    );

    expect(find.text('Mengetik...'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    scrollController.dispose();
    composerController.dispose();
  });
}
