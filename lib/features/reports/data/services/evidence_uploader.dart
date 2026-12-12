import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Pengunggah bukti (foto/screenshot) ke Supabase Storage.
///
/// Bucket `report-evidence` dibuat oleh admin di dashboard Supabase. Bila
/// bucket belum tersedia, [upload] mengembalikan `null` dan pemanggil
/// melanjutkan tanpa lampiran — bukti bersifat opsional.
///
/// Layer ini sengaja tidak bergantung pada `image_picker`: presentation
/// layer membaca byte dari Berkas yang dipilih pengguna lalu meneruskannya
/// ke sini, sehingga web/Android/iOS punya satu jalur kode yang sama.
///
/// Privasi: nama file memakai prefix acak (bukan nama asli siswa) dan
/// disimpan pada folder per laporan.
class EvidenceUploader {
  EvidenceUploader({SupabaseClient? client}) : _client = client;

  final SupabaseClient? _client;

  SupabaseClient get client => _client ?? Supabase.instance.client;

  static const String bucketId = 'report-evidence';

  /// Mengunggah satu file bukti dan mengembalikan path objeknya di bucket.
  ///
  /// Mengembalikan `null` bila upload gagal (bucket belum ada, kuota
  /// habis, atau jaringan bermasalah).
  Future<String?> upload({
    required String reportId,
    required Uint8List bytes,
    required String fileName,
  }) async {
    try {
      final String objectName =
          '$reportId/${DateTime.now().microsecondsSinceEpoch}'
          '${_extensionOf(fileName)}';

      await client.storage.from(bucketId).uploadBinary(
        objectName,
        bytes,
        fileOptions: const FileOptions(
          contentType: 'image/png',
          upsert: false,
        ),
      );
      return objectName;
    } catch (_) {
      // Lampiran bersifat opsional: kegagalan upload tidak membatalkan
      // pengiriman laporan.
      return null;
    }
  }

  String _extensionOf(String name) {
    final int dot = name.lastIndexOf('.');
    if (dot < 0 || name.length - dot > 5) return '.jpg';
    return name.substring(dot).toLowerCase();
  }
}
