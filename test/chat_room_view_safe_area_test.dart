import 'package:antibully_app/shared/widgets/chat_room_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('chat content stays clear of system bar insets', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final ScrollController scrollController = ScrollController();
    final TextEditingController composerController = TextEditingController();
    addTearDown(scrollController.dispose);
    addTearDown(composerController.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(400, 800),
            padding: EdgeInsets.only(top: 32, bottom: 28),
            viewPadding: EdgeInsets.only(top: 32, bottom: 28),
          ),
          child: ChatRoomView(
            header: const SizedBox(height: 48, child: Text('Chat header')),
            scrollController: scrollController,
            messages: const [],
            isLoading: false,
            isNotFound: false,
            isTeacherView: false,
            emptyState: const Text('Empty chat'),
            notFoundState: const Text('Not found'),
            quickReplyLabels: const [],
            onQuickReplySelected: (_) {},
            composerController: composerController,
            onSend: () {},
          ),
        ),
      ),
    );

    expect(tester.getTopLeft(find.text('Chat header')).dy, 32);
    expect(
      tester.getBottomRight(find.byType(TextField)).dy,
      lessThanOrEqualTo(772),
    );
  });
}
