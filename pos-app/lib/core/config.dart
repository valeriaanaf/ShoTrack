import 'package:flutter/foundation.dart';

/// Pengaturan alamat API backend Laravel.
class AppConfig {
  /// Alamat dasar API.
  /// Emulator Android memakai 10.0.2.2 karena 127.0.0.1 di sana berarti emulator itu sendiri.
  static String get baseUrl {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api';
    }
    return 'http://127.0.0.1:8000/api'; // Chrome dan Windows
  }
}