import 'package:dio/dio.dart';

import 'api_client.dart';

/// Daftar baris data dari API.
typedef Daftar = List<Map<String, dynamic>>;

/// Mengirim data (POST/PUT/DELETE) ke API. Mengembalikan (pesan server, berhasil atau tidak).
Future<(String, bool)> kirimData(
  String method,
  String path,
  Map<String, dynamic> data,
) async {
  try {
    final res = await ApiClient.instance.dio.request(
      path,
      data: data,
      options: Options(method: method),
    );
    final ok = res.statusCode == 200 || res.statusCode == 201;
    return ('${res.data['message'] ?? (ok ? 'Berhasil.' : 'Gagal.')}', ok);
  } catch (_) {
    return ('Tidak bisa terhubung ke server.', false);
  }
}

/// Mengambil daftar (GET) dari API. Mengembalikan (data, pesan error).
Future<(Daftar?, String?)> ambilDaftar(String path) async {
  try {
    final res = await ApiClient.instance.dio.get(path);
    if (res.statusCode == 200) {
      return (Daftar.from(res.data), null);
    }
    return (null, '${res.data['message'] ?? 'Gagal memuat data.'}');
  } catch (_) {
    return (null, 'Tidak bisa terhubung ke server.');
  }
}
