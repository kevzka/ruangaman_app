import '../../../../features/auth/domain/user_role.dart';

/// Label anonim yang dipakai database pada view bermasking.
const String kAnonymousStudentLabel = 'Anonymous Student';
const String kAnonymousTeacherLabel = 'Anonymous Teacher';

/// Label anonim yang ditampilkan ke pengguna (Bahasa Indonesia).
const String kAnonymousStudentLabelId = 'Siswa Anonim';
const String kAnonymousTeacherLabelId = 'Guru Anonim';

/// Menerjemahkan label anonim dari database ke label Bahasa Indonesia.
String localizeAnonymousLabel(String? raw) {
  if (raw == null || raw.isEmpty) return '';
  if (raw.toLowerCase() == 'anonymous student') return kAnonymousStudentLabelId;
  if (raw.toLowerCase() == 'anonymous teacher') return kAnonymousTeacherLabelId;
  return raw;
}

/// Status lifecycle sebuah laporan (cerminan enum `report_status`).
enum ReportStatus {
  open('open'),
  claimed('claimed'),
  inProgress('in_progress'),
  resolved('resolved'),
  closed('closed');

  const ReportStatus(this.value);

  /// Nilai yang disimpan di database.
  final String value;

  static ReportStatus fromValue(String? raw) {
    switch (raw) {
      case 'claimed':
        return ReportStatus.claimed;
      case 'in_progress':
        return ReportStatus.inProgress;
      case 'resolved':
        return ReportStatus.resolved;
      case 'closed':
        return ReportStatus.closed;
      default:
        return ReportStatus.open;
    }
  }

  /// Label yang tampil di UI (mengikuti label prototype Figma).
  String get label {
    switch (this) {
      case ReportStatus.open:
        return 'Baru';
      case ReportStatus.claimed:
      case ReportStatus.inProgress:
        return 'Diproses';
      case ReportStatus.resolved:
      case ReportStatus.closed:
        return 'Selesai';
    }
  }

  /// True bila laporan sudah tidak aktif (tidak perlu balasan lagi).
  bool get isFinished =>
      this == ReportStatus.resolved || this == ReportStatus.closed;

  /// True bila guru sudah mengambil alih percakapan.
  bool get isHandled => this != ReportStatus.open;
}

/// Kategori kejadian yang tersedia (cerminan check constraint DB).
enum ReportCategory {
  perundungan('perundungan', 'Perundungan'),
  kekerasanFisik('kekerasan_fisik', 'Kekerasan fisik'),
  kekerasanVerbal('kekerasan_verbal', 'Kekerasan verbal'),
  penindakan('penindakan', 'Penindakan'),
  pencurian('pencurian', 'Pencurian'),
  intimidasi('intimidasi', 'Intimidasi'),
  diskriminasi('diskriminasi', 'Diskriminasi'),
  cyberbullying('cyberbullying', 'Cyberbullying'),
  lainnya('lainnya', 'Lainnya');

  const ReportCategory(this.value, this.label);

  final String value;
  final String label;

  static ReportCategory fromValue(String? raw) {
    for (final ReportCategory category in ReportCategory.values) {
      if (category.value == raw) return category;
    }
    return ReportCategory.lainnya;
  }
}

/// Status pengiriman satu pesan pada tampilan chat.
///
/// Dipakai untuk optimistic UI: pesan tampil seketika saat dikirim, lalu
/// ikon status berubah dari spinner menjadi single check setelah server
/// mengonfirmasi.
enum MessageDeliveryStatus {
  /// Pesan sedang dikirim ke server (menampilkan loading).
  sending,

  /// Pesan sudah tersimpan di server (menampilkan single check).
  sent,

  /// Pesan gagal dikirim (menampilkan ikon gagal).
  failed;

  bool get isSending => this == MessageDeliveryStatus.sending;
}

/// Entitas laporan yang sudah dimasking oleh view `reports_masked`.
class Report {
  const Report({
    required this.id,
    required this.ticketCode,
    required this.title,
    required this.description,
    required this.category,
    required this.isStudentAnonymous,
    required this.status,
    required this.createdAt,
    this.studentName,
    this.teacherName,
    this.assignedTeacherId,
    this.lastMessagePreview,
    this.lastMessageAt,
    this.updatedAt,
    this.claimedAt,
    this.resolvedAt,
  });

  final String id;
  final String ticketCode;
  final String title;
  final String description;
  final ReportCategory category;
  final bool isStudentAnonymous;
  final ReportStatus status;
  final DateTime createdAt;

  /// Nama pelapor (sudah dimasking DB menjadi "Anonymous Student" bila anonim).
  final String? studentName;

  /// Nama guru yang menangani (sudah dimasking DB).
  final String? teacherName;

  final String? assignedTeacherId;
  final String? lastMessagePreview;

  /// Waktu pesan terakhir masuk ke percakapan.
  final DateTime? lastMessageAt;

  /// Waktu baris laporan terakhir diperbarui.
  final DateTime? updatedAt;

  /// Waktu laporan diklaim guru.
  final DateTime? claimedAt;

  /// Waktu laporan diselesaikan.
  final DateTime? resolvedAt;

  /// Nama pelapor siap tampil (Bahasa Indonesia).
  String get displayStudentName => localizeAnonymousLabel(studentName);

  /// Nama guru siap tampil (Bahasa Indonesia).
  String get displayTeacherName => localizeAnonymousLabel(teacherName);

  /// True bila guru sudah mengambil alih percakapan.
  bool get isHandled => status.isHandled;

  /// True bila laporan masih menunggu guru (status open).
  bool get isOpen => status == ReportStatus.open;

  factory Report.fromRow(Map<String, dynamic> row) {
    return Report(
      id: '${row['id'] ?? ''}',
      ticketCode: '${row['ticket_code'] ?? ''}',
      title: '${row['title'] ?? ''}',
      description: '${row['description'] ?? ''}',
      category: ReportCategory.fromValue(row['category'] as String?),
      isStudentAnonymous: row['is_student_anonymous'] == true,
      status: ReportStatus.fromValue(row['status'] as String?),
      createdAt:
          DateTime.tryParse('${row['created_at'] ?? ''}') ?? DateTime.now(),
      studentName: row['student_name'] as String?,
      teacherName: row['teacher_name'] as String?,
      assignedTeacherId: row['assigned_teacher_id'] as String?,
      lastMessagePreview: row['last_message_preview'] as String?,
      lastMessageAt: DateTime.tryParse('${row['last_message_at'] ?? ''}'),
      updatedAt: DateTime.tryParse('${row['updated_at'] ?? ''}'),
      claimedAt: DateTime.tryParse('${row['claimed_at'] ?? ''}'),
      resolvedAt: DateTime.tryParse('${row['resolved_at'] ?? ''}'),
    );
  }
}

/// Ringkasan satu percakapan yang sedang ditangani guru.
///
/// Dipakai pada blok "Pesan belum dibaca" di Beranda Guru: berisi laporan
/// terkait, jumlah pesan siswa yang belum dijawab guru, serta cuplikan
/// pesan terakhir.
class TeacherThreadSummary {
  const TeacherThreadSummary({
    required this.report,
    required this.unreadCount,
    this.lastMessageAt,
    this.lastMessagePreview,
  });

  /// Laporan yang menjadi thread percakapan.
  final Report report;

  /// Jumlah pesan dari siswa yang belum dibalas guru.
  final int unreadCount;

  /// Waktu pesan terakhir pada thread.
  final DateTime? lastMessageAt;

  /// Cuplikan pesan terakhir pada thread.
  final String? lastMessagePreview;

  String get ticketCode => report.ticketCode;

  bool get hasUnread => unreadCount > 0;
}

/// Peran pengirim pesan pada percakapan.
enum ReportSenderRole {
  siswa('student'),
  guru('teacher');

  const ReportSenderRole(this.value);

  final String value;

  static ReportSenderRole fromValue(String? raw) =>
      raw == 'teacher' ? ReportSenderRole.guru : ReportSenderRole.siswa;

  /// Peran yang setara pada domain auth.
  UserRole get userRole =>
      this == ReportSenderRole.guru ? UserRole.teacher : UserRole.student;
}

/// Satu pesan pada percakapan laporan (sudah dimasking oleh view
/// `report_messages_masked`).
class ReportMessage {
  const ReportMessage({
    required this.id,
    required this.reportId,
    required this.content,
    required this.senderRole,
    required this.createdAt,
    this.senderName,
    this.isTeacherAnonymous = false,
    this.deliveryStatus = MessageDeliveryStatus.sent,
    this.localId,
  });

  final String id;
  final String reportId;
  final String content;
  final ReportSenderRole senderRole;
  final DateTime createdAt;

  /// Nama pengirim yang sudah dimasking DB.
  final String? senderName;

  final bool isTeacherAnonymous;

  /// Status pengiriman untuk tampilan optimistic UI.
  final MessageDeliveryStatus deliveryStatus;

  /// Id lokal sementara untuk pesan yang belum dikonfirmasi server.
  /// Null untuk pesan yang berasal dari server.
  final String? localId;

  bool get isFromTeacher => senderRole == ReportSenderRole.guru;

  /// Nama pengirim siap tampil (Bahasa Indonesia).
  String get displaySenderName => localizeAnonymousLabel(senderName);

  /// Salinan pesan dengan status pengiriman baru.
  ReportMessage copyWith({
    String? id,
    String? reportId,
    MessageDeliveryStatus? deliveryStatus,
    String? localId,
    DateTime? createdAt,
  }) {
    return ReportMessage(
      id: id ?? this.id,
      reportId: reportId ?? this.reportId,
      content: content,
      senderRole: senderRole,
      createdAt: createdAt ?? this.createdAt,
      senderName: senderName,
      isTeacherAnonymous: isTeacherAnonymous,
      deliveryStatus: deliveryStatus ?? this.deliveryStatus,
      localId: localId ?? this.localId,
    );
  }

  factory ReportMessage.fromRow(Map<String, dynamic> row) {
    return ReportMessage(
      id: '${row['id'] ?? ''}',
      reportId: '${row['report_id'] ?? ''}',
      content: '${row['content'] ?? ''}',
      senderRole: ReportSenderRole.fromValue(row['sender_role'] as String?),
      createdAt:
          DateTime.tryParse('${row['created_at'] ?? ''}') ?? DateTime.now(),
      senderName: row['sender_name'] as String?,
      isTeacherAnonymous: row['is_teacher_anonymous'] == true,
      deliveryStatus: MessageDeliveryStatus.sent,
    );
  }
}
