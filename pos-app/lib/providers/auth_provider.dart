import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/api_client.dart';

// Menyimpan status login (token dan data pengguna) untuk seluruh aplikasi.
class AuthProvider extends ChangeNotifier {
  Map<String, dynamic>? user; // Data pengguna yang login (name, username, role)
  bool loading = true; // True selama aplikasi memeriksa login yang tersimpan

  bool get isLoggedIn => ApiClient.instance.token != null && user != null;
  bool get isAdmin => user?['role'] == 'admin';

  /// Dipanggil saat aplikasi dibuka: memakai token tersimpan kalau masih berlaku.
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('token');
    if (saved != null) {
      ApiClient.instance.token = saved;
      try {
        // Cek ke server: token masih berlaku atau tidak (401)
        final res = await ApiClient.instance.dio.get('/me');
        if (res.statusCode == 200) {
          user = Map<String, dynamic>.from(res.data);
        } else {
          await _hapusToken();
        }
      } catch (_) {
        await _hapusToken();
      }
    }
    loading = false;
    notifyListeners();
  }

  // Login. Mengembalikan null kalau berhasil, atau pesan error untuk ditampilkan.
  Future<String?> login(String username, String password) async {
    try {
      final res = await ApiClient.instance.dio.post(
        '/login',
        data: {'username': username, 'password': password},
      );
      if (res.statusCode != 200) {
        return res.data['message']?.toString() ?? 'Login gagal.'; // contoh: 422
      }
      ApiClient.instance.token = res.data['token'];
      user = Map<String, dynamic>.from(res.data['user']);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', res.data['token']); // Simpan di perangkat
      notifyListeners(); // Memberi tahu main.dart agar pindah ke halaman utama
      return null;
    } catch (e) {
      return 'Tidak bisa terhubung ke server. Pastikan backend berjalan';
    }
  }

  // Logout: menhapus token di server dan di perangkat.
  Future<void> logout() async {
    try {
      await ApiClient.instance.dio.post('/logout');
    } catch (_) {}
    await _hapusToken();
    notifyListeners();
  }

  Future<void> _hapusToken() async {
    ApiClient.instance.token = null;
    user = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
  }
}
