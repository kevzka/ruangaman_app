/// Peran pengguna RuangAman. Hanya dua role sesuai keputusan produk:
/// `student` dan `teacher` (mapping ke enum `public.user_role` di Supabase).
enum UserRole {
  student('student', 'Saya Siswa', 'Siswa'),
  teacher('teacher', 'Saya Guru', 'Guru');

  const UserRole(this.value, this.label, this.shortLabel);

  /// Nilai yang disimpan di database (`profiles.role`).
  final String value;

  /// Label tombol pada halaman pilih peran.
  final String label;

  /// Label singkat untuk subtitle / badge.
  final String shortLabel;

  static UserRole fromValue(String? value) {
    return UserRole.values.firstWhere(
      (UserRole r) => r.value == value,
      orElse: () => UserRole.student,
    );
  }
}
