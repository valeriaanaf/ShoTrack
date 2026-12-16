import 'package:dio/dio.dart';

import 'api_client.dart';

// Mengirim data (POST atau PUT) ke API. Mengembalikan (Pesan dari server, berhasil atau tidak)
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
