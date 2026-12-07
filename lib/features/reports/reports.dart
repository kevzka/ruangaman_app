/// Barrel export untuk fitur `reports`.
///
/// Fitur ini memuat domain laporan/percakapan, repository Supabase, serta
/// controller yang dipakai halaman siswa dan guru.
library;

export 'data/repositories/supabase_report_repository.dart';
export 'domain/entities/report.dart';
export 'domain/repositories/report_repository.dart';
export 'presentation/state/chat_room_controller.dart';
export 'presentation/state/report_controller.dart';
