import 'package:flutter/material.dart';

import '../../../core/config/app_config.dart';

/// Logo RuangAman berbasis gambar.
///
/// Sumber file diatur lewat [AppConfig.logoPath] agar penggantian logo
/// cukup dilakukan di satu tempat (konfigurasi aplikasi).
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      AppConfig.logoPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (BuildContext context, Object error, StackTrace? stack) {
        // Fallback agar UI tidak hancur bila asset gagal dimuat.
        return Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFF4F7CAC),
            borderRadius: BorderRadius.circular(size * 0.28),
          ),
          child: Icon(
            Icons.shield_rounded,
            color: Colors.white,
            size: size * 0.5,
          ),
        );
      },
    );
  }
}
