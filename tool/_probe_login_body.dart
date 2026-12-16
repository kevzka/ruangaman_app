// Probe: verifikasi akun hasil seed script reset bisa login + role terbaca.
import 'dart:convert';
import 'dart:io';

const String base = 'https://jequgiqgsuolzencmqfy.supabase.co';
const String apikey = 'sb_publishable_YFW9Uv3K_itbVx3vYWnwEg_mI4avdLX';
const String password = 'RuangAman123';

const List<List<String>> akun = <List<String>>[
  <String>['siswa.budi@sma-1.sch.id', 'student'],
  <String>['siswa.dewi@sma-1.sch.id', 'student'],
  <String>['guru.andi@sma-1.sch.id', 'teacher'],
  <String>['guru.siti@sma-1.sch.id', 'teacher'],
];

Future<void> main() async {
  for (final List<String> a in akun) {
    final HttpClient client = HttpClient();
    final HttpClientRequest req = await client.postUrl(
      Uri.parse('$base/auth/v1/token?grant_type=password'),
    );
    req.headers.set('apikey', apikey);
    req.headers.set('Content-Type', 'application/json');
    req.write(jsonEncode(<String, dynamic>{
      'email': a[0],
      'password': password,
    }));
    final HttpClientResponse res = await req.close();
    final String body = await res.transform(utf8.decoder).join();
    client.close();

    if (res.statusCode != 200) {
      stdout.writeln('FAIL ${a[0]} -> ${res.statusCode} $body');
      continue;
    }
    final Map<String, dynamic> data = jsonDecode(body) as Map<String, dynamic>;
    final String token = data['access_token'] as String;

    // Ambil role dari profiles memakai token tersebut.
    final HttpClient c2 = HttpClient();
    final HttpClientRequest r2 = await c2.getUrl(
      Uri.parse('$base/rest/v1/profiles?select=role,full_name,email'),
    );
    r2.headers.set('apikey', apikey);
    r2.headers.set('Authorization', 'Bearer $token');
    final HttpClientResponse res2 = await r2.close();
    final String body2 = await res2.transform(utf8.decoder).join();
    c2.close();

    stdout.writeln('OK ${a[0]} | http=${res.statusCode} | profil=$body2');
  }
}
