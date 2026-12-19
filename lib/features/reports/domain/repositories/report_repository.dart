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
    ReportOrigin origin,
  });

  /// Mencari laporan milik siswa saat ini berdasarkan kode tiket.
  Future<ReportResult<Report>> findByTicketCode(String ticketCode);

  /// Daftar semua laporan milik siswa saat ini.
  Future<ReportResult<List<Report>>> myReports();

  /// Daftar laporan yang terlihat oleh guru (antrean terbuka + klaim sendiri).
  ///
  /// Hanya memuat tiket yang dibuat lewat Form Laporan
  /// (`origin = 'form'`).
  Future<ReportResult<List<Report>>> teacherReports();

  /// Daftar tiket Chat Langsung yang terlihat guru (`origin = 'chat'`).
  ///
  /// Dipakai untuk menghitung antrean chat terpisah pada Beranda Guru.
  Future<ReportResult<List<Report>>> teacherChatReports();

  /// Mencari satu thread guru berdasarkan kode tiket.
  ///
  /// Batasi oleh RLS: guru hanya menemukan thread yang masih terbuka atau
  /// yang sudah ia klaim sendiri.
  Future<ReportResult<Report>> teacherReportByTicketCode(String ticketCode);

  /// Ringkasan percakapan yang sedang ditangani guru.
  ///
  /// Mengembalikan thread yang sudah diklaim guru beserta jumlah pesan
  /// siswa yang belum dibalas.
  Future<ReportResult<List<TeacherThreadSummary>>> teacherThreads();

  /// Ringkasan Chat Langsung (`origin = 'chat'`), termasuk yang belum
  /// diklaim guru.
  ///
  /// Dipakai untuk antrean Chat Langsung pada Beranda Guru.
  Future<ReportResult<List<TeacherThreadSummary>>> teacherChatThreads();

  /// Ringkasan semua laporan yang memiliki setidaknya satu pesan.
  ///
  /// Dipakai oleh halaman "Pesan" guru; tidak membatasi asal laporan.
  Future<ReportResult<List<TeacherThreadSummary>>> teacherMessageThreads();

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

  /// Stream realtime untuk seluruh laporan yang dapat dilihat siswa saat ini.
  Stream<List<Report>> watchMyReports();

  /// Stream realtime untuk ringkasan thread yang ditangani guru.
  ///
  /// Mengembalikan thread yang sudah diklaim guru beserta jumlah pesan
  /// siswa yang belum dibalas.
  Stream<List<TeacherThreadSummary>> watchTeacherThreads();

  /// Stream realtime untuk seluruh percakapan Chat Langsung (G5).
  Stream<List<TeacherThreadSummary>> watchTeacherChatThreads();

  /// Stream ringkasan semua laporan yang memiliki pesan.
  Stream<List<TeacherThreadSummary>> watchTeacherMessageThreads();

  /// Stream realtime untuk daftar ticket Chat Langsung yang terlihat guru.
  Stream<List<Report>> watchTeacherChatReports();

  /// Stream realtime untuk pesan pada satu percakapan.
  Stream<List<ReportMessage>> watchMessages(String reportId);
}
