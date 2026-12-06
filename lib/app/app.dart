import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_theme.dart';
import '../features/auth/presentation/state/auth_controller.dart';
import 'di/auth_scope.dart';
import 'router/app_router.dart';

/// Root widget aplikasi.
class AntiBullyApp extends StatefulWidget {
  const AntiBullyApp({super.key, required this.authController});

  final AuthController authController;

  @override
  State<AntiBullyApp> createState() => _AntiBullyAppState();
}

class _AntiBullyAppState extends State<AntiBullyApp> {
  late final GoRouter _router = buildAppRouter(widget.authController);

  @override
  Widget build(BuildContext context) {
    return AuthScope(
      controller: widget.authController,
      child: MaterialApp.router(
        title: 'antiBully app',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        routerConfig: _router,
      ),
    );
  }
}
