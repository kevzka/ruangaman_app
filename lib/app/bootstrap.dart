import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config/app_config.dart';
import '../features/auth/data/repositories/supabase_auth_repository.dart';
import '../features/auth/presentation/state/auth_controller.dart';
import 'app.dart';

/// Inisialisasi Supabase, memulihkan sesi, lalu menjalankan aplikasi.
Future<void> bootstrapMain() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabaseAnonKey,
  );

  final AuthController authController = AuthController(
    SupabaseAuthRepository(),
  );
  await authController.bootstrap();

  runApp(AntiBullyApp(authController: authController));
}
