import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/config/app_config.dart';
import '../../domain/entities/auth_account.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/user_role.dart';

/// Implementasi repository autentikasi berbasis Supabase Auth.
///
/// Identitas login:
/// - Akun lama (dummy) memakai email sekolah, mis. `guru.andi@sma-1.sch.id`.
/// - Akun baru (hasil revisi register) memakai nomor HP yang dipetakan ke
///   email sintetis `hp<nomor>@sma-1.sch.id`.
///
/// Alur register memakai Edge Function `register-user` agar email otomatis
/// terkonfirmasi tanpa perlu layanan email.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository({SupabaseClient? client, http.Client? httpClient})
    : _client = client ?? Supabase.instance.client,
      _http = httpClient ?? http.Client();

  final SupabaseClient _client;
  final http.Client _http;

  @override
  Future<AuthAccount?> currentAccount() async {
    return _loadAccount(_client.auth.currentUser);
  }

  @override
  Stream<AuthAccount?> authStateChanges() {
    return _client.auth.onAuthStateChange.asyncMap((AuthState state) async {
      if (state.event == AuthChangeEvent.signedOut) return null;
      return _loadAccount(state.session?.user);
    }).asBroadcastStream();
  }

  @override
  Future<AuthResult> signIn({
    required String identifier,
    required String password,
  }) async {
    final String trimmed = identifier.trim();
    if (trimmed.isEmpty || password.isEmpty) {
      return const AuthResult.failure('Email/nomor HP dan kata sandi wajib diisi.');
    }

    final String email = _isEmail(trimmed)
        ? trimmed
        : AppConfig.syntheticEmailFromPhone(trimmed);

    try {
      final AuthResponse response = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      if (response.session == null) {
        return const AuthResult.failure(
          'Email/nomor HP atau kata sandi salah.',
        );
      }
      final AuthAccount? account = await _loadAccount(response.user);
      if (account == null) {
        return const AuthResult.failure('Data profil akun tidak ditemukan.');
      }
      return AuthResult.success(account);
    } on AuthException catch (error) {
      return AuthResult.failure(_readableError(error.message));
    } catch (_) {
      return const AuthResult.failure(
        'Gagal masuk. Periksa koneksi internetmu.',
      );
    }
  }

  @override
  Future<AuthResult> register({
    required String fullName,
    required String phoneNumber,
    required String password,
    required UserRole role,
  }) async {
    try {
      final http.Response response = await _http.post(
        Uri.parse(AppConfig.registerFunctionUrl),
        headers: <String, String>{
          'Content-Type': 'application/json',
          'apikey': AppConfig.supabaseAnonKey,
        },
        body: jsonEncode(<String, Object?>{
          'full_name': fullName,
          'phone': phoneNumber,
          'password': password,
          'role': role.value,
        }),
      );

      final Map<String, dynamic> body = response.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode >= 400) {
        return AuthResult.failure(
          '${body['error'] ?? 'Pendaftaran gagal. Coba lagi beberapa saat.'}',
        );
      }

      final String email =
          '${body['email'] ?? AppConfig.syntheticEmailFromPhone(phoneNumber)}';

      final AuthResponse signIn = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      if (signIn.session == null) {
        return const AuthResult.failure(
          'Akun berhasil dibuat. Silakan masuk dengan nomor HP dan kata sandi.',
        );
      }

      final AuthAccount? account = await _loadAccount(signIn.user);
      if (account == null) {
        return const AuthResult.failure('Data profil akun tidak ditemukan.');
      }
      return AuthResult.success(account);
    } on http.ClientException {
      return const AuthResult.failure(
        'Gagal terhubung ke server. Periksa koneksi internetmu.',
      );
    } catch (_) {
      return const AuthResult.failure('Pendaftaran gagal. Coba lagi beberapa saat.');
    }
  }

  @override
  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  /// Membaca profil caller. Prioritas dari `profiles`, fallback ke metadata Auth.
  Future<AuthAccount?> _loadAccount(User? user) async {
    if (user == null) return null;

    final Object? data = await _client
        .from('profiles')
        .select('id, role, full_name, email, phone, nis')
        .eq('id', user.id)
        .maybeSingle();

    if (data is Map<String, dynamic>) {
      return AuthAccount.fromProfile(data);
    }

    return AuthAccount.fromMetadata(
      id: user.id,
      email: user.email ?? '',
      metadata: user.userMetadata ?? <String, dynamic>{},
    );
  }

  bool _isEmail(String value) => value.contains('@');

  String _readableError(String message) {
    final String lower = message.toLowerCase();
    if (lower.contains('invalid login credentials')) {
      return 'Email/nomor HP atau kata sandi salah.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Akun belum dikonfirmasi. Hubungi admin sekolah.';
    }
    if (lower.contains('rate limit') || lower.contains('too many')) {
      return 'Terlalu banyak percobaan. Coba lagi beberapa saat lagi.';
    }
    return 'Gagal masuk. Silakan coba lagi.';
  }
}
