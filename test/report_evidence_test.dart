import 'package:antibully_app/features/reports/data/services/evidence_uploader.dart';
import 'package:antibully_app/features/reports/domain/entities/report_evidence.dart';
import 'helpers/fake_report_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('EvidenceUploader validasi', () {
    test('memetakan MIME dari ekstensi berkas', () {
      expect(EvidenceUploader.mimeTypeFor('foto.jpg'), 'image/jpeg');
      expect(EvidenceUploader.mimeTypeFor('foto.JPEG'), 'image/jpeg');
      expect(EvidenceUploader.mimeTypeFor('layar.PNG'), 'image/png');
      expect(EvidenceUploader.mimeTypeFor('gambar.webp'), 'image/webp');
      expect(EvidenceUploader.mimeTypeFor('dokumen.pdf'), 'application/pdf');
      expect(EvidenceUploader.mimeTypeFor('bukti'), isNull);
      expect(EvidenceUploader.mimeTypeFor('arsip.gif'), isNull);
    });

    test('menolak ukuran di atas 5 MB', () {
      expect(EvidenceUploader.sizeError(5 * 1024 * 1024), isNull);
      expect(EvidenceUploader.sizeError(5 * 1024 * 1024 + 1), isNotNull);
    });

    test('menolak format yang tidak didukung', () {
      expect(EvidenceUploader.extensionError('foto.jpg'), isNull);
      expect(EvidenceUploader.extensionError('arsip.gif'), isNotNull);
    });
  });

  group('ReportEvidence', () {
    test('fromRow membaca hanya kolom ber-grant', () {
      final ReportEvidence evidence = ReportEvidence.fromRow(
        <String, dynamic>{
          'id': 'ev-1',
          'report_id': 'r-1',
          'storage_path': 'r-1/1737412800000.png',
          'file_name': 'layar.png',
          'mime_type': 'image/png',
          'file_size': 2048,
          'created_at': '2026-01-20T10:00:00.000Z',
        },
      );

      expect(evidence.id, 'ev-1');
      expect(evidence.reportId, 'r-1');
      expect(evidence.storagePath, 'r-1/1737412800000.png');
      expect(evidence.fileName, 'layar.png');
      expect(evidence.mimeType, 'image/png');
      expect(evidence.fileSizeBytes, 2048);
      expect(evidence.isImage, isTrue);
      expect(evidence.isPdf, isFalse);
    });

    test('fromRow aman terhadap nilai kosong', () {
      final ReportEvidence evidence = ReportEvidence.fromRow(
        <String, dynamic>{},
      );

      expect(evidence.id, '');
      expect(evidence.fileName, 'bukti');
      expect(evidence.fileSizeBytes, 0);
      expect(evidence.sizeLabel, '-');
    });

    test('sizeLabel memformat B, KB, dan MB', () {
      ReportEvidence build(int size) => ReportEvidence(
            id: 'e',
            reportId: 'r',
            storagePath: 'p',
            fileName: 'f',
            mimeType: 'image/png',
            fileSizeBytes: size,
          );

      expect(build(500).sizeLabel, '500 B');
      expect(build(2048).sizeLabel, '2 KB');
      expect(build(1536).sizeLabel, '1.5 KB');
      expect(build(2048 * 1024).sizeLabel, '2 MB');
      expect(build(1572864).sizeLabel, '1.5 MB');
    });
  });

  group('FakeReportRepository evidence', () {
    test('saveEvidenceMetadata menyimpan dan mengembalikan metadata', () async {
      final FakeReportRepository repository = FakeReportRepository();

      final result = await repository.saveEvidenceMetadata(
        reportId: 'r-1',
        storagePath: 'r-1/1737412800000.png',
        fileName: 'layar.png',
        mimeType: 'image/png',
        fileSizeBytes: 2048,
      );

      expect(result.isSuccess, isTrue);
      expect(result.data?.storagePath, 'r-1/1737412800000.png');
      expect(repository.evidenceList, hasLength(1));
      expect(repository.lastSavedEvidence?.mimeType, 'image/png');
    });

    test('saveEvidenceMetadata gagal bila failOnSaveEvidence aktif', () async {
      final FakeReportRepository repository = FakeReportRepository(
        failOnSaveEvidence: true,
      );

      final result = await repository.saveEvidenceMetadata(
        reportId: 'r-1',
        storagePath: 'r-1/1737412800000.png',
        fileName: 'layar.png',
        mimeType: 'image/png',
        fileSizeBytes: 2048,
      );

      expect(result.isSuccess, isFalse);
      expect(repository.evidenceList, isEmpty);
    });

    test('evidences difilter per laporan', () async {
      final FakeReportRepository repository = FakeReportRepository(
        evidenceList: <ReportEvidence>[
          const ReportEvidence(
            id: 'ev-1',
            reportId: 'r-1',
            storagePath: 'r-1/1.png',
            fileName: 'satu.png',
            mimeType: 'image/png',
            fileSizeBytes: 100,
          ),
          const ReportEvidence(
            id: 'ev-2',
            reportId: 'r-2',
            storagePath: 'r-2/2.pdf',
            fileName: 'dua.pdf',
            mimeType: 'application/pdf',
            fileSizeBytes: 200,
          ),
        ],
      );

      final result = await repository.evidences('r-1');

      expect(result.isSuccess, isTrue);
      expect(result.data, hasLength(1));
      expect(result.data?.first.id, 'ev-1');
    });
  });
}
