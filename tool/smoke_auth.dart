// Smoke test backend (bukan bagian dari aplikasi).
//
// Menjalankan alur auth yang dipakai Flutter terhadap Supabase nyata:
//  1. login akun dummy guru (email sekolah)
//  2. login akun dummy siswa (email sekolah)
//  3. login akun hasil register (nomor HP -> email sintetis)
//  4. register akun baru lalu login
//
// Jalankan: flutter pub run tool/smoke_auth.dart
//
// ignore_for_file: avoid_print
import 'dart:convert';

import 'package:http/http.dart' as http;

const String supabaseUrl = 'https://jequgiqgsuolzencmqfy.supabase.co';
const String anonKey = 'sb_publishable_YFW9Uv3K_itbVx3vYWnwEg_mI4avdLX';

Future<Map<String, dynamic>> login(String email, String password) async {
  final http.Response res = await http.post(
    Uri.parse('$supabaseUrl/auth/v1/token?grant_type=password'),
    headers: <String, String>{
      'Content-Type': 'application/json',
      'apikey': anonKey,
    },
    body: jsonEncode(<String, String>{'email': email, 'password': password}),
  );
  final Map<String, dynamic> body =
      jsonDecode(res.body) as Map<String, dynamic>;
  return <String, dynamic>{'status': res.statusCode, 'body': body};
}

Future<Map<String, dynamic>> register(
  String name,
  String phone,
  String password,
  String role,
) async {
  final http.Response res = await http.post(
    Uri.parse('$supabaseUrl/functions/v1/register-user'),
    headers: <String, String>{
      'Content-Type': 'application/json',
      'apikey': anonKey,
    },
    body: jsonEncode(<String, String>{
      'full_name': name,
      'phone': phone,
      'password': password,
      'role': role,
    }),
  );
  final Map<String, dynamic> body =
      jsonDecode(res.body) as Map<String, dynamic>;
  return <String, dynamic>{'status': res.statusCode, 'body': body};
}

Future<void> main() async {
  const String password = 'RuangAman123';

  final Map<String, dynamic> teacher = await login(
    'guru.andi@sma-1.sch.id',
    password,
  );
  print('login guru dummy      : ${teacher['status']}');

  final Map<String, dynamic> student = await login(
    'siswa.budi@sma-1.sch.id',
    password,
  );
  print('login siswa dummy     : ${student['status']}');

  final Map<String, dynamic> phoneLogin = await login(
    'hp081234567892@sma-1.sch.id',
    password,
  );
  print('login via nomor HP    : ${phoneLogin['status']}');

  final Map<String, dynamic> reg = await register(
    'Sari Wulandari',
    '081234567893',
    password,
    'student',
  );
  print('register akun baru    : ${reg['status']} ${reg['body']}');

  if (reg['status'] == 200) {
    final String email = '${reg['body']['email']}';
    final Map<String, dynamic> after = await login(email, password);
    print('login setelah register: ${after['status']}');
  }
}
