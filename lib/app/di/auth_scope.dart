import 'package:flutter/widgets.dart';

import '../../features/auth/presentation/state/auth_controller.dart';

/// Menyediakan [AuthController] ke seluruh widget di bawahnya.
class AuthScope extends InheritedNotifier<AuthController> {
  const AuthScope({
    super.key,
    required AuthController controller,
    required super.child,
  }) : super(notifier: controller);

  static AuthController of(BuildContext context) {
    final AuthScope? scope = context
        .dependOnInheritedWidgetOfExactType<AuthScope>();
    assert(scope != null, 'AuthScope tidak ditemukan pada context ini.');
    return scope!.notifier!;
  }

  /// Versi tanpa dependensi (untuk event handler).
  static AuthController read(BuildContext context) {
    final AuthScope? scope = context
        .getInheritedWidgetOfExactType<AuthScope>();
    assert(scope != null, 'AuthScope tidak ditemukan pada context ini.');
    return scope!.notifier!;
  }
}
