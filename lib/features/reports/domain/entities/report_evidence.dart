/// Satu berkas bukti pada laporan (metadata dari tabel `report_evidence`).
///
/// Kolom `uploaded_by` TIDAK dibaca dari database (tidak ber-grant ke klien),
/// sehingga identitas asli pengunggah tidak pernah masuk payload jaringan.
/// Isi berkas dibaca lewat signed URL dari bucket privat `report-evidence`.
class ReportEvidence {
  const ReportEvidence({
    required this.id,
    required this.reportId,
    required this.storagePath,
    required this.fileName,
    required this.mimeType,
    required this.fileSizeBytes,
    this.createdAt,
  });

  final String id;
  final String reportId;

  /// Path objek di bucket `report-evidence`
  /// (mis. `<reportId>/1737412800000.png`).
  final String storagePath;

  /// Nama berkas asli yang dipilih siswa.
  final String fileName;

  /// MIME tercatat saat unggah (mis. `image/jpeg`).
  final String mimeType;

  /// Ukuran berkas dalam byte.
  final int fileSizeBytes;

  final DateTime? createdAt;

  factory ReportEvidence.fromRow(Map<String, dynamic> row) {
    return ReportEvidence(
      id: '${row['id'] ?? ''}',
      reportId: '${row['report_id'] ?? ''}',
      storagePath: '${row['storage_path'] ?? ''}',
      fileName: (row['file_name'] as String?)?.isNotEmpty == true
          ? row['file_name'] as String
          : 'bukti',
      mimeType: row['mime_type'] as String? ?? 'application/octet-stream',
      fileSizeBytes: (row['file_size'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse('${row['created_at'] ?? ''}'),
    );
  }

  bool get isPdf => mimeType == 'application/pdf';

  bool get isImage => mimeType.startsWith('image/');

  /// Ukuran siap tampil (Bahasa Indonesia), mis. "1,5 MB" atau "340 KB".
  String get sizeLabel {
    if (fileSizeBytes <= 0) return '-';
    if (fileSizeBytes < 1024) return '$fileSizeBytes B';
    final double kb = fileSizeBytes / 1024;
    if (kb < 1024) return '${_trim(kb)} KB';
    return '${_trim(kb / 1024)} MB';
  }

  /// Angka dengan maksimal satu desimal tanpa ".0" di akhir.
  static String _trim(double value) {
    final String fixed = value.toStringAsFixed(1);
    return fixed.endsWith('.0') ? fixed.substring(0, fixed.length - 2) : fixed;
  }
}
