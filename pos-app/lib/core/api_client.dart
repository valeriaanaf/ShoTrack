import 'package:dio/dio.dart';

import 'config.dart';

/// Klien HTTP tunggal untuk seluruh aplikasi.
/// Dipakai dengan: ApiClient.instance.dio.get('/products')
class ApiClient {
  ApiClient._() {
    dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
        headers: {'Accept': 'application/json'},
        // Respons 4xx (422, 403, 409) tetap dibaca sebagai respons biasa agar pesannya bisa ditampilkan.
        // Hanya 5xx (server rusak) yang dianggap error.
        validateStatus: (status) => status != null && status < 500,
      ),
    );

    // Setiap request otomatis membawa token kalau sudah login
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
      ),
    );
  }

  /// Satu-satunya objek ApiClient (singleton)
  static final ApiClient instance = ApiClient._();

  late final Dio dio;

  /// Token login, diisi setelah login berhasil
  String? token;
}
