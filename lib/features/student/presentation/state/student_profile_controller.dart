import 'package:flutter/foundation.dart';

/// State lokal untuk halaman "Profil Saya" milik siswa.
///
/// Sumber desain: Figma `antiBully` -> `13 Prototype Student App`
/// -> frame `Profil Saya` (360 x 800).
///
/// Catatan: toggle "Mode Anonim" dan "Notifikasi" pada prototype bersifat
/// preferensi tampilan. Keduanya disimpan di memori selama sesi berjalan dan
/// belum ditulis ke backend `profiles` (menunggu perintah koneksi database).
class StudentProfileController extends ChangeNotifier {
  bool _anonymousMode = true;
  bool _notificationsEnabled = false;

  /// Mode anonim aktif secara default sesuai prototype.
  bool get anonymousMode => _anonymousMode;

  /// Notifikasi tidak aktif secara default sesuai prototype.
  bool get notificationsEnabled => _notificationsEnabled;

  void setAnonymousMode(bool value) {
    if (_anonymousMode == value) return;
    _anonymousMode = value;
    notifyListeners();
  }

  void setNotificationsEnabled(bool value) {
    if (_notificationsEnabled == value) return;
    _notificationsEnabled = value;
    notifyListeners();
  }
}
