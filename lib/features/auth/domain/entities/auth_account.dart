import '../../domain/user_role.dart';

/// Profil pengguna yang sudah terautentikasi.
class AuthAccount {
  const AuthAccount({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    this.phone,
    this.nis,
  });

  final String id;
  final String email;
  final String fullName;
  final UserRole role;
  final String? phone;
  final String? nis;

  factory AuthAccount.fromProfile(Map<String, dynamic> row) {
    return AuthAccount(
      id: '${row['id'] ?? ''}',
      email: '${row['email'] ?? ''}',
      fullName: '${row['full_name'] ?? ''}',
      role: UserRole.fromValue(row['role'] as String?),
      phone: row['phone'] as String?,
      nis: row['nis'] as String?,
    );
  }

  factory AuthAccount.fromMetadata({
    required String id,
    required String email,
    required Map<String, dynamic> metadata,
  }) {
    return AuthAccount(
      id: id,
      email: email,
      fullName: '${metadata['full_name'] ?? ''}',
      role: UserRole.fromValue(metadata['role'] as String?),
      phone: metadata['phone'] as String?,
    );
  }
}
