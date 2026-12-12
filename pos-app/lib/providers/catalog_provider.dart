import 'package:flutter/foundation.dart' hide Category;

import '../core/api_client.dart';
import '../models/models.dart';

/// Menyimpan data menu, kategori, diskon, dan pengaturan outlet dari server.
class CatalogProvider extends ChangeNotifier {
  List<Category> categories = [];
  List<Product> products = [];
  List<Discount> discounts = [];
  Map<String, dynamic>? store; // data outlet (nama, alamat, Wi-Fi) untuk struk
  double taxPercent = 0;
  bool loading = false;
  String? error;

  /// Memuat keempat data sekaligus (paralel) supaya lebih cepat.
  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final dio = ApiClient.instance.dio;
      final hasil = await Future.wait([
        dio.get('/categories'),
        dio.get('/products'),
        dio.get('/discounts'),
        dio.get('/settings'),
      ]);
      if (hasil.any((r) => r.statusCode != 200)) {
        error = 'Gagal memuat data menu.';
      } else {
        categories = (hasil[0].data as List)
            .map((e) => Category.fromJson(e))
            .toList();
        products = (hasil[1].data as List)
            .map((e) => Product.fromJson(e))
            .toList();
        discounts = (hasil[2].data as List)
            .map((e) => Discount.fromJson(e))
            .toList();
        store = Map<String, dynamic>.from(hasil[3].data);
        taxPercent =
            double.tryParse('${store!['tax_percent']}') ?? 0; // kosong = 0%
      }
    } catch (_) {
      error = 'Tidak bisa terhubung ke server.';
    }
    loading = false;
    notifyListeners();
  }
}
