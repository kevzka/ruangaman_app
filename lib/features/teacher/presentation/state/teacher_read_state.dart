/// Penyimpanan lokal id thread yang sudah dibaca guru.
///
/// Ini murni state antarmuka (bukan data bisnis), sehingga tidak disimpan
/// di database. Dipakai bersama oleh Beranda Guru dan Ruang Chat Guru agar
/// penanda "belum dibaca" konsisten saat berpindah halaman.
class TeacherReadState {
  TeacherReadState._();

  static final Set<String> _readThreadIds = <String>{};

  /// Menandai thread sebagai sudah dibaca.
  static void markAsRead(String reportId) {
    if (reportId.isEmpty) return;
    _readThreadIds.add(reportId);
  }

  /// True bila thread sudah pernah dibuka/dibaca guru.
  static bool isRead(String reportId) => _readThreadIds.contains(reportId);

  /// Menghapus semua penanda baca (dipakai saat logout atau refresh penuh).
  static void reset() => _readThreadIds.clear();
}
