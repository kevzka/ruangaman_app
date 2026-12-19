import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Hasil satu operasi unggah bukti.
///
/// Tidak ada lagi penelanan error: pemanggil wajib memeriksa [isSuccess]
/// dan menampilkan [errorMessage] bila gagal.
class EvidenceUploadResult {
  const EvidenceUploadResult.success({
    required this.objectPath,
    required this.mimeType,
    required this.fileSizeBytes,
  }) : errorMessage = null;

  const EvidenceUploadResult.failure(this.errorMessage)
    : objectPath = null,
      mimeType = null,
      fileSizeBytes = null;

  /// Path objek di bucket (mis. `<reportId>/1737412800000.png`).
  final String? objectPath;

  /// MIME yang dipakai saat unggah (mis. `image/jpeg`).
  final String? mimeType;

  /// Ukuran berkas dalam byte.
  final int? fileSizeBytes;

  /// Pesan ramah pengguna bila gagal.
  final String? errorMessage;

  bool get isSuccess => errorMessage == null;
}

/// Pengunggah bukti (foto/screenshot/PDF) ke Supabase Storage.
///
/// Bucket `report-evidence` bersifat privat: siswa hanya boleh mengunggah ke
/// folder laporannya sendiri (`<reports.id>/<timestamp><ext>`), dan berkas
/// hanya bisa dibaca lewat signed URL oleh pemilik atau guru yang
/// ditugaskan (dilakukan lewat repository).
///
/// Layer ini sengaja tidak bergantung pada `image_picker`: presentation
/// layer membaca byte dari berkas yang dipilih pengguna lalu meneruskannya
/// ke sini, sehingga web/Android/iOS punya satu jalur kode yang sama.
class EvidenceUploader {
  EvidenceUploader({SupabaseClient? client}) : _client = client;

  final SupabaseClient? _client;

  SupabaseClient get client => _client ?? Supabase.instance.client;

  static const String bucketId = 'report-evidence';

  /// Batas ukuran berkas bukti (5 MB, mengikuti konfigurasi bucket).
  static const int maxBytes = 5 * 1024 * 1024;

  /// MIME yang diizinkan bucket beserta ekstensinya.
  static const Map<String, String> mimeByExtension = <String, String>{
    '.jpg': 'image/jpeg',
    '.jpeg': 'image/jpeg',
    '.png': 'image/png',
    '.webp': 'image/webp',
    '.pdf': 'application/pdf',
  };

  /// Pesan error bila ukuran berkas melebihi [maxBytes]; `null` bila valid.
  static String? sizeError(int byteLength) {
    if (byteLength <= maxBytes) return null;
    return 'Ukuran berkas maksimal 5 MB.';
  }

  /// Pesan error bila ekstensi tidak didukung; `null` bila valid.
  static String? extensionError(String fileName) {
    if (mimeTypeFor(fileName) != null) return null;
    return 'Format berkas harus JPG, PNG, WebP, atau PDF.';
  }

  /// MIME dari nama berkas; `null` bila ekstensinya tidak didukung.
  static String? mimeTypeFor(String fileName) {
    return mimeByExtension[_extensionOf(fileName)];
  }

  /// Ekstensi ter-normalisasi (huruf kecil, termasuk titik) dari nama
  /// berkas; string kosong bila tidak ada.
  static String _extensionOf(String name) {
    final int dot = name.lastIndexOf('.');
    if (dot < 0 || name.length - dot > 5) return '';
    return name.substring(dot).toLowerCase();
  }

  /// Mengunggah satu file bukti dan mengembalikan hasil eksplisit.
  ///
  /// Gagal validasi (ukuran/format) maupun kegagalan jaringan dikembalikan
  /// sebagai [EvidenceUploadResult.failure] — TIDAK lagi ditelan diam-diam.
  /// Bukti tetap bersifat opsional: pemanggil menampilkan pesan lalu
  /// melanjutkan aliran tanpa lampiran.
  Future<EvidenceUploadResult> upload({
    required String reportId,
    required Uint8List bytes,
    required String fileName,
  }) async {
    final String? mimeType = mimeTypeFor(fileName);
    if (mimeType == null) {
      return const EvidenceUploadResult.failure(
        'Format berkas harus JPG, PNG, WebP, atau PDF.',
      );
    }
    final String? sizeMessage = sizeError(bytes.length);
    if (sizeMessage != null) {
      return EvidenceUploadResult.failure(sizeMessage);
    }

    final String extension = _extensionOf(fileName);
    final String objectName =
        '$reportId/${DateTime.now().microsecondsSinceEpoch}$extension';

    try {
      await client.storage.from(bucketId).uploadBinary(
        objectName,
        bytes,
        fileOptions: FileOptions(
          contentType: mimeType,
          upsert: false,
        ),
      );
      return EvidenceUploadResult.success(
        objectPath: objectName,
        mimeType: mimeType,
        fileSizeBytes: bytes.length,
      );
    } catch (error) {
      return EvidenceUploadResult.failure(_uploadErrorMessage(error));
    }
  }

  /// Menerjemahkan error Storage menjadi pesan yang bisa dipahami siswa.
  static String _uploadErrorMessage(Object error) {
    final String raw = error.toString().toLowerCase();
    if (raw.contains('bucket not found') || raw.contains('404')) {
      return 'Layanan bukti belum tersedia. Laporan tetap terkirim.';
    }
    if (raw.contains('row-level security') ||
        raw.contains('403') ||
        raw.contains('permission')) {
      return 'Kamu tidak punya izin mengunggah bukti untuk laporan ini.';
    }
    if (raw.contains('payload too large') || raw.contains('413')) {
      return 'Ukuran berkas maksimal 5 MB.';
    }
    return 'Bukti gagal diunggah. Periksa koneksi internetmu.';
  }
}
