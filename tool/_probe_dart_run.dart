import 'dart:convert';
import 'dart:io';

void main() {
  stdout.writeln(jsonEncode(<String, bool>{'ok': true}));
}
