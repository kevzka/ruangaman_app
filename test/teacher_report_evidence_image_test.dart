import 'package:antibully_app/features/reports/domain/entities/report_evidence.dart';
import 'package:antibully_app/features/reports/domain/repositories/report_repository.dart';
import 'package:antibully_app/features/teacher/presentation/widgets/teacher_report_evidence_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_view/photo_view.dart';

void main() {
  const ReportEvidence evidence = ReportEvidence(
    id: 'evidence-1',
    reportId: 'report-1',
    storagePath: 'report-1/123.png',
    fileName: 'bukti.png',
    mimeType: 'image/png',
    fileSizeBytes: 1024,
  );

  testWidgets('thumbnail membuka viewer full-screen dengan kontrol', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TeacherReportEvidenceImage(
            evidence: evidence,
            createSignedUrl: (ReportEvidence _) async =>
                const ReportResult<String>.success(
                  'https://example.test/signed-image',
                ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('bukti.png'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey<String>('report-evidence-thumbnail')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(PhotoView), findsOneWidget);
    expect(find.byTooltip('Tutup'), findsOneWidget);
    expect(find.byTooltip('Putar 90°'), findsOneWidget);
    expect(find.byTooltip('Reset zoom dan rotasi'), findsOneWidget);

    final PhotoView photoView = tester.widget<PhotoView>(
      find.byType(PhotoView),
    );
    await tester.tap(find.byTooltip('Putar 90°'));
    expect(photoView.controller?.rotation, closeTo(1.5708, 0.001));
    await tester.tap(find.byTooltip('Reset zoom dan rotasi'));
    expect(photoView.controller?.rotation, 0);

    await tester.tap(find.byTooltip('Tutup'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(PhotoView), findsNothing);
  });
}
