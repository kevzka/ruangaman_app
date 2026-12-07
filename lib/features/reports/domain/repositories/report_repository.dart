import '../entities/report.dart';

/// Hasil operasi laporan: sukses atau gagal dengan pesan ramah pengguna.
class ReportResult<T> {
  const ReportResult.success(this.data) : errorMessage = null;
  const ReportResult.failure(this.errorMessage) : data = null;

  final T? data;
  final String? errorMessage;

  bool get isSuccess => errorMessage == null;
}

/// Kontrak repository laporan / percakapan.
///
/// Seluruh pembacaan data memakai view bermasking
/// (`reports_masked`, `report_messages_masked`) supaya identitas asli tidak
/// pernah keluar ke jaringan saat mode anonim aktif.
abstract class ReportRepository {
  /// Membuat laporan baru dan mengembalikan kode tiket.
  Future<ReportResult<Report>> createReport({
    required String title,
    String description,
    ReportCategory category,
    bool isAnonymous,
  });

  /// Mencari laporan milik siswa saat ini berdasarkan kode tiket.
  Future<ReportResult<Report>> findByTicketCode(String ticketCode);

  /// Daftar semua laporan milik siswa saat ini.
  Future<ReportResult<List<Report>>> myReports();

  /// Daftar laporan yang terlihat oleh guru (antrean terbuka + klaim sendiri).
  Future<ReportResult<List<Report>>> teacherReports();

  /// Ambil satu laporan berdasarkan id (dibatasi RLS).
  Future<ReportResult<Report>> reportById(String reportId);

  /// Membaca pesan-pesan pada satu percakapan.
  Future<ReportResult<List<ReportMessage>>> messages(String reportId);

  /// Mengirim pesan sebagai siswa.
  Future<ReportResult<ReportMessage>> sendMessage({
    required String reportId,
    required String content,
  });

  /// Guru membalas sekaligus mengklaim laporan (atomic, race-condition safe).
  Future<ReportResult<ReportMessage>> replyAndClaim({
    required String reportId,
    required String content,
    required bool isAnonymous,
  });

  /// Guru mengubah status laporan.
  Future<ReportResult<Report>> updateStatus({
    required String reportId,
    required ReportStatus status,
  });

  /// Stream realtime untuk perubahan laporan.
  Stream<List<Report>> watchReports();

  /// Stream realtime untuk pesan pada satu percakapan.
  Stream<List<ReportMessage>> watchMessages(String reportId);
}
