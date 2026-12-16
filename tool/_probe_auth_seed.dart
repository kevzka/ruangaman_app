// Probe: signup via REST lalu login, untuk memastikan pola seed akun uji.
import 'dart:convert';
import 'dart:io';

const String base = 'https://jequgiqgsuolzencmqfy.supabase.co';
const String apikey = 'sb_publishable_YFW9Uv3K_itbVx3vYWnwEg_mI4avdLX';
const String email = 'probe.signup.test@sma-1.sch.id';
const String password = 'RuangAman123';

Future<String> post(String path, Map<String, dynamic> body) async {
  final HttpClient client = HttpClient();
  final HttpClientRequest req = await client.postUrl(Uri.parse('$base$path'));
  req.headers.set('apikey', apikey);
  req.headers.set('Content-Type', 'application/json');
  req.write(jsonEncode(body));
  final HttpClientResponse res = await req.close();
  final String text = await res.transform(utf8.decoder).join();
  client.close();
  return 'STATUS=${res.statusCode} BODY=${text.substring(0, text.length > 400 ? 400 : text.length)}';
}

Future<void> main() async {
  stdout.writeln('SIGNUP: ${await post('/auth/v1/signup', <String, dynamic>{'email': email, 'password': password})}');
  stdout.writeln('LOGIN_BEFORE_CONFIRM: ${await post('/auth/v1/token?grant_type=password', <String, dynamic>{'email': email, 'password': password})}');
}
