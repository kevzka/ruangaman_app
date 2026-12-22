import '../entities/report.dart';
import '../entities/report_evidence.dart';

/// Hasil operasi laporan: sukses atau gagal dengan pesan ramah pengguna.
enum ReportErrorCode { notFound }

class ReportResult<T> {
  const ReportResult.success(this.data) : errorMessage = null, errorCode = null;
  const ReportResult.failure(this.errorMessage, {this.errorCode}) : data = null;

  final T? data;
  final String? errorMessage;
  final ReportErrorCode? errorCode;

  bool get isSuccess => errorMessage == null;
}

abstract interface class ChatTypingSession {
  Stream<bool> get otherIsTyping;

  Future<void> setTyping(bool isTyping);

  Future<void> close();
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

  /// Daftar laporan milik siswa yang memiliki setidaknya satu pesan.
  Future<ReportResult<List<Report>>> myMessageReports();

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
  /// siswa yang belum dibaca guru.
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

  /// Membuka kanal realtime privat untuk status mengetik pada satu percakapan.
  ChatTypingSession openTypingSession({
    required String reportId,
    required ReportSenderRole senderRole,
  });

  /// Daftar laporan siswa yang memiliki pesan guru sesudah batas baca siswa.
  Future<ReportResult<List<String>>> studentUnreadReportIds();

  /// Menyimpan batas pesan terakhir yang sudah dibaca siswa.
  Future<ReportResult<void>> markStudentThreadRead({
    required String reportId,
    required String lastMessageId,
  });

  /// Menyimpan bahwa guru telah membaca pesan sampai [lastMessageId].
  Future<ReportResult<void>> markTeacherThreadRead({
    required String reportId,
    required String lastMessageId,
  });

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

  /// Menyimpan metadata satu berkas bukti setelah berhasil diunggah ke
  /// bucket `report-evidence`.
  ///
  /// Kolom `uploaded_by` diisi trigger server — klien tidak boleh
  /// mengirimnya. Dipanggil SETELAH [EvidenceUploader.upload] sukses.
  Future<ReportResult<ReportEvidence>> saveEvidenceMetadata({
    required String reportId,
    required String storagePath,
    required String fileName,
    required String mimeType,
    required int fileSizeBytes,
  });

  /// Daftar berkas bukti pada satu laporan (hanya kolom ber-grant).
  Future<ReportResult<List<ReportEvidence>>> evidences(String reportId);

  /// Signed URL unduhan sementara untuk satu berkas bukti.
  ///
  /// Bucket bersifat privat sehingga `getPublicUrl` tidak dapat dipakai.
  Future<ReportResult<String>> evidenceDownloadUrl(
    String storagePath, {
    int expiresInSeconds,
  });

  /// Stream realtime untuk perubahan laporan.
  Stream<List<Report>> watchReports();

  /// Stream realtime untuk seluruh laporan yang dapat dilihat siswa saat ini.
  Stream<List<Report>> watchMyReports();

  /// Stream realtime untuk laporan siswa yang memiliki setidaknya satu pesan.
  Stream<List<Report>> watchMyMessageReports();

  /// Stream realtime untuk daftar laporan siswa dengan pesan guru belum dibaca.
  Stream<List<String>> watchStudentUnreadReportIds();

  /// Stream realtime untuk ringkasan thread yang ditangani guru.
  ///
  /// Mengembalikan thread yang sudah diklaim guru beserta jumlah pesan
  /// siswa yang belum dibaca guru.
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
