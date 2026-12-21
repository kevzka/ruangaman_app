import 'package:flutter/foundation.dart';

import '../../../reports/domain/entities/report.dart';
import '../../../reports/domain/repositories/report_repository.dart';

/// Kategori kejadian pada form laporan S2 (Langkah 1).
///
/// Nilainya dipetakan ke [ReportCategory] yang dipahami database. Label
/// diambil dari prototype Figma `S2 L1 - Form Laporan (Langkah 1)`.
enum ReportIncidentType {
  fisik('Fisik', ReportCategory.kekerasanFisik),
  verbal('Verbal', ReportCategory.kekerasanVerbal),
  sosial('Sosial/Dikucilkan', ReportCategory.perundungan),
  cyberbullying('Cyberbullying', ReportCategory.cyberbullying),
  lainnya('Lainnya', ReportCategory.lainnya);

  const ReportIncidentType(this.label, this.category);

  final String label;
  final ReportCategory category;
}

/// Lokasi / platform kejadian (Langkah 1).
class ReportLocation {
  const ReportLocation(this.group, this.detail);

  /// Kelompok lokasi, mis. "Kelas".
  final String group;

  /// Rincian lokasi, mis. "Kelas 9B".
  final String detail;

  String get label =>
      detail.trim().isEmpty ? group : '$group - ${detail.trim()}';
}

/// Daftar pilihan lokasi sesuai bottom sheet Figma `OV LOC`.
const List<ReportLocation> kReportLocationOptions = <ReportLocation>[
  ReportLocation('Kelas', 'Kelas 9B'),
  ReportLocation('Kelas', 'Kelas 8A'),
  ReportLocation('Kelas', 'Kelas 10B'),
  ReportLocation('Kantin', 'Kantin sekolah'),
  ReportLocation('Toilet', 'Toilet siswa'),
  ReportLocation('Lapangan', 'Lapangan'),
  ReportLocation('Media Sosial', 'Media sosial'),
  ReportLocation('Grup Chat', 'Grup chat kelas'),
  ReportLocation('Lainnya', ''),
];

/// Controller formulir laporan siswa (S2, 3 langkah).
///
/// Tahap:
/// 1. Apa yang terjadi? — jenis kejadian, lokasi/platform, waktu kejadian.
/// 2. Ceritakan singkat. — kronologi + bukti (opsional).
/// 3. Atur privasi. — ringkasan + pilihan anonim.
///
/// Validasi dilakukan per langkah. Laporan dikirim lewat RPC `create_report`
/// sehingga kode tiket dibuat server.
class StudentReportFormController extends ChangeNotifier {
  StudentReportFormController({required ReportRepository repository})
    : _repository = repository;

  final ReportRepository _repository;

  /// Langkah aktif (1..3).
  int _step = 1;

  ReportIncidentType? _incidentType;
  ReportLocation? _location;
  String _otherLocationDetail = '';
  DateTime _occurredAt = DateTime.now();

  String _narrative = '';
  bool _hasEvidence = false;
  bool _isAnonymous = true;

  /// Field yang gagal validasi (null berarti tidak ada error).
  String? _invalidField;

  bool _isSubmitting = false;
  String? _errorMessage;

  /// Maksimal panjang kronologi (sesuai prototype: 500 karakter).
  static const int maxNarrativeLength = 500;

  int get step => _step;

  ReportIncidentType? get incidentType => _incidentType;

  ReportLocation? get location => _location;

  bool get isOtherLocation => _location?.group == 'Lainnya';

  String get otherLocationDetail => _otherLocationDetail;

  DateTime get occurredAt => _occurredAt;

  String get narrative => _narrative;

  bool get hasEvidence => _hasEvidence;

  bool get isAnonymous => _isAnonymous;

  String? get invalidField => _invalidField;

  bool get isSubmitting => _isSubmitting;

  String? get errorMessage => _errorMessage;

  /// Jumlah karakter kronologi yang terpakai.
  int get narrativeLength => _narrative.length;

  /// Sisa karakter yang boleh dipakai.
  int get narrativeRemaining => maxNarrativeLength - narrativeLength;

  /// Ringkasan laporan (Langkah 3).
  String get summaryCategoryLabel => _incidentType?.label ?? '-';

  String get summaryLocationLabel => _location?.label ?? '-';

  String get summaryTimeLabel => formatOccurredAt(_occurredAt);

  String get summaryEvidenceLabel =>
      _hasEvidence ? 'Dilampirkan' : 'Tidak dilampirkan';

  /// Memilih jenis kejadian.
  void selectIncidentType(ReportIncidentType type) {
    _incidentType = type;
    _invalidField = null;
    notifyListeners();
  }

  /// Memilih lokasi kejadian.
  void selectLocation(ReportLocation location) {
    _location = location.group == 'Lainnya'
        ? ReportLocation('Lainnya', _otherLocationDetail)
        : location;
    _invalidField = null;
    notifyListeners();
  }

  void setOtherLocationDetail(String value) {
    _otherLocationDetail = value;
    if (isOtherLocation) {
      _location = ReportLocation('Lainnya', value);
    }
    if (_invalidField == 'otherLocation' && value.trim().isNotEmpty) {
      _invalidField = null;
    }
    notifyListeners();
  }

  /// Mengubah waktu kejadian.
  void setOccurredAt(DateTime value) {
    _occurredAt = value;
    notifyListeners();
  }

  /// Mengubah isi kronologi.
  void setNarrative(String value) {
    _narrative = value.length > maxNarrativeLength
        ? value.substring(0, maxNarrativeLength)
        : value;
    if (_invalidField == 'narrative' && _narrative.trim().isNotEmpty) {
      _invalidField = null;
    }
    notifyListeners();
  }

  /// Menandai bukti sudah dipilih (byte file disimpan di state halaman).
  void setHasEvidence(bool value) {
    _hasEvidence = value;
    notifyListeners();
  }

  /// Mengubah pilihan privasi.
  void setAnonymous(bool value) {
    _isAnonymous = value;
    notifyListeners();
  }

  /// Melanjutkan ke langkah berikutnya.
  ///
  /// Mengembalikan `false` bila validasi gagal; field yang bermasalah
  /// ditandai supaya halaman menampilkan pesan error (state `S2 ERR`).
  bool next() {
    if (_step == 1) {
      if (_incidentType == null) {
        _invalidField = 'incidentType';
        notifyListeners();
        return false;
      }
      if (_location == null) {
        _invalidField = 'location';
        notifyListeners();
        return false;
      }
      if (isOtherLocation && _otherLocationDetail.trim().isEmpty) {
        _invalidField = 'otherLocation';
        notifyListeners();
        return false;
      }
      _step = 2;
      _invalidField = null;
      notifyListeners();
      return true;
    }

    if (_step == 2) {
      if (_narrative.trim().isEmpty) {
        _invalidField = 'narrative';
        notifyListeners();
        return false;
      }
      _step = 3;
      _invalidField = null;
      notifyListeners();
      return true;
    }

    return true;
  }

  /// Kembali ke langkah sebelumnya.
  void back() {
    if (_step <= 1) return;
    _step -= 1;
    _invalidField = null;
    notifyListeners();
  }

  /// Mengirim laporan ke server.
  ///
  /// Mengembalikan laporan yang berhasil dibuat, atau `null` bila gagal.
  /// Judul laporan dibuat dari 60 karakter pertama kronologi, sama seperti
  /// jalur chat.
  Future<Report?> submit() async {
    if (_isSubmitting) return null;
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    final ReportResult<Report> result = await _repository.createReport(
      title: _buildTitle(),
      description: _buildDescription(),
      category: _incidentType?.category ?? ReportCategory.lainnya,
      isAnonymous: _isAnonymous,
      origin: ReportOrigin.form,
    );

    _isSubmitting = false;

    if (!result.isSuccess) {
      _errorMessage = result.errorMessage;
      notifyListeners();
      return null;
    }

    notifyListeners();
    return result.data;
  }

  /// Judul laporan otomatis: 60 karakter pertama kronologi.
  String _buildTitle() {
    String summary = _narrative.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (summary.length > 60) {
      summary = '${summary.substring(0, 57)}...';
    }
    return summary.isEmpty ? 'Laporan kejadian' : summary;
  }

  /// Deskripsi laporan: kronologi + metadata lokasi, waktu, dan bukti.
  ///
  /// Metadata disisipkan sebagai baris terpisah agar kronologi tetap mudah
  /// dibaca guru.
  String _buildDescription() {
    final StringBuffer buffer = StringBuffer(_narrative.trim());
    buffer.write('\n\n---\n');
    buffer.write('Lokasi: $summaryLocationLabel\n');
    buffer.write('Waktu: $summaryTimeLabel\n');
    buffer.write('Bukti: $summaryEvidenceLabel');
    return buffer.toString();
  }

  /// Format waktu kejadian gaya Figma: `12 Nov 2025, 09:15`.
  static String formatOccurredAt(DateTime value) {
    const List<String> months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final String hour = value.hour.toString().padLeft(2, '0');
    final String minute = value.minute.toString().padLeft(2, '0');
    return '${value.day} ${months[value.month - 1]} ${value.year}, $hour:$minute';
  }
}
