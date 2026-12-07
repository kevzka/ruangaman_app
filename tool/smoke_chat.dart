// Smoke test fitur chat siswa terhadap Supabase nyata.
//
// Menguji alur yang dipakai Flutter:
//  1. login akun siswa dummy
//  2. create_report -> membuat laporan + kode tiket
//  3. my_report_by_ticket_code -> mencari laporan milik siswa itu
//  4. insert pesan -> terkirim ke report_messages
//  5. guru melihat laporan (queue terbuka)
//  6. guru klaim via teacher_reply_and_claim
//  7. siswa tetap bisa membaca & mengirim pesan
//
// Jalankan: dart run tool/smoke_chat.dart
//
// ignore_for_file: avoid_print
import 'dart:convert';

import 'package:http/http.dart' as http;

const String supabaseUrl = 'https://jequgiqgsuolzencmqfy.supabase.co';
const String anonKey = 'sb_publishable_YFW9Uv3K_itbVx3vYWnwEg_mI4avdLX';
const String password = 'RuangAman123';

Map<String, String> headers(String token) => <String, String>{
  'Content-Type': 'application/json',
  'apikey': anonKey,
  'Authorization': 'Bearer $token',
};

Future<Map<String, dynamic>> login(String email) async {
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

Future<void> main() async {
  final Map<String, dynamic> student = await login('siswa.budi@sma-1.sch.id');
  final Map<String, dynamic> teacher = await login('guru.andi@sma-1.sch.id');
  print('login siswa : ${student['status']}');
  print('login guru  : ${teacher['status']}');

  final String studentToken = '${student['body']['access_token']}';
  final String teacherToken = '${teacher['body']['access_token']}';

  // 1. create_report
  final http.Response createRes = await http.post(
    Uri.parse('$supabaseUrl/rest/v1/rpc/create_report'),
    headers: headers(studentToken),
    body: jsonEncode(<String, dynamic>{
      'p_title': 'Uji smoke test chat',
      'p_description': 'Dibuat oleh tool smoke_chat',
      'p_category': 'perundungan',
      'p_anonymous': true,
    }),
  );
  print('create_report : ${createRes.statusCode} ${createRes.body}');
  if (createRes.statusCode != 200) return;
  final Map<String, dynamic> report =
      jsonDecode(createRes.body) as Map<String, dynamic>;
  final String reportId = '${report['id']}';
  final String ticketCode = '${report['ticket_code']}';

  // 2. my_report_by_ticket_code
  final http.Response findRes = await http.post(
    Uri.parse('$supabaseUrl/rest/v1/rpc/my_report_by_ticket_code'),
    headers: headers(studentToken),
    body: jsonEncode(<String, dynamic>{'p_ticket_code': ticketCode}),
  );
  print('find_by_code  : ${findRes.statusCode}');

  // 3. insert pesan siswa
  final http.Response sendRes = await http.post(
    Uri.parse('$supabaseUrl/rest/v1/report_messages'),
    headers: headers(studentToken),
    body: jsonEncode(<String, dynamic>{
      'report_id': reportId,
      'content': 'Halo Bu, saya butuh bantuan.',
    }),
  );
  print('send message  : ${sendRes.statusCode} ${sendRes.body}');

  // 4. guru melihat antrean terbuka lewat view bermasking
  final http.Response teacherList = await http.get(
    Uri.parse(
      '$supabaseUrl/rest/v1/reports_masked?select=id,ticket_code,status,'
      'student_name&order=created_at.desc&limit=5',
    ),
    headers: headers(teacherToken),
  );
  print('teacher queue : ${teacherList.statusCode} ${teacherList.body}');

  // 5. guru klaim + balas
  final http.Response claimRes = await http.post(
    Uri.parse('$supabaseUrl/rest/v1/rpc/teacher_reply_and_claim'),
    headers: headers(teacherToken),
    body: jsonEncode(<String, dynamic>{
      'p_report_id': reportId,
      'p_content': 'Halo, terima kasih sudah menghubungi.',
      'p_anonymous': false,
    }),
  );
  print('reply&claim   : ${claimRes.statusCode} ${claimRes.body}');

  // 6. guru kedua harus gagal klaim
  final Map<String, dynamic> teacher2 = await login('guru.siti@sma-1.sch.id');
  final String teacher2Token = '${teacher2['body']['access_token']}';
  final http.Response claim2Res = await http.post(
    Uri.parse('$supabaseUrl/rest/v1/rpc/teacher_reply_and_claim'),
    headers: headers(teacher2Token),
    body: jsonEncode(<String, dynamic>{
      'p_report_id': reportId,
      'p_content': 'Saya juga mau membantu.',
      'p_anonymous': false,
    }),
  );
  print('claim guru 2  : ${claim2Res.statusCode} ${claim2Res.body}');

  // 7. guru kedua harus blocked RLS
  final http.Response teacher2List = await http.get(
    Uri.parse(
      '$supabaseUrl/rest/v1/reports_masked?select=id&ticket_code=eq.$ticketCode',
    ),
    headers: headers(teacher2Token),
  );
  print('guru2 blocked : ${teacher2List.statusCode} ${teacher2List.body}');

  // 8. siswa membaca pesan (view bermasking)
  final http.Response studentMessages = await http.get(
    Uri.parse(
      '$supabaseUrl/rest/v1/report_messages_masked?select=content,sender_name,'
      'sender_role&report_id=eq.$reportId&order=created_at.asc',
    ),
    headers: headers(studentToken),
  );
  print('student msgs  : ${studentMessages.statusCode} ${studentMessages.body}');

  // 9. cleanup
  final http.Response cleanup = await http.delete(
    Uri.parse('$supabaseUrl/rest/v1/reports?id=eq.$reportId'),
    headers: headers(teacherToken),
  );
  print('cleanup       : ${cleanup.statusCode}');
}
