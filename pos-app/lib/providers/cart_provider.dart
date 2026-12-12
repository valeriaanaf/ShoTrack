import 'package:flutter/foundation.dart';

import '../models/models.dart';

// Satu baris di keranjang: menu dan jumlahnya.
class CartItem {
  final Product product;
  int qty;
  CartItem(this.product, this.qty);
}

// Menyimpan keranjang, data pesanan, dan menghitung total
class CartProvider extends ChangeNotifier {
  final Map<int, CartItem> items = {}; // key = id menu
  Discount? discount;
  String orderType = 'dine_in'; // dine_in | takeaway
  String tableNo = '';
  String customerName = '';
  double taxPercent = 0;

  int qtyOf(int productId) => items[productId]?.qty ?? 0;
  bool get kosong => items.isEmpty;
  int get jumlahItem => items.values.fold(0, (s, i) => s + i.qty);

  // Rumus sama dengan server (TransactionController::store)
  double get subtotal =>
      items.values.fold<double>(0, (s, i) => s + i.product.price * i.qty);
  double get discountAmount => discount?.potongan(subtotal) ?? 0;
  double get tax =>
      ((subtotal - discountAmount) * taxPercent / 100).roundToDouble();
  double get total => subtotal - discountAmount + tax;

  // Menambah satu menu. Menu bertanda stok tidak boleh melebihi stok yang ada.
  void tambah(Product p) {
    if (p.trackStock && qtyOf(p.id) >= p.stock) return;
    items.update(p.id, (i) {
      i.qty++;
      return i;
    }, ifAbsent: () => CartItem(p, 1));
    notifyListeners();
  }

  // Mengurangi satu menu: kalau jumlahnya 0, maka dihapus dari keranjang.
  void kurang(Product p) {
    final i = items[p.id];
    if (i == null) return;
    i.qty--;
    if (i.qty <= 0) items.remove(p.id);
    notifyListeners();
  }

  void setDiscount(Discount? d) {
    discount = d;
    notifyListeners();
  }

  /// Mengganti jenis pesanan: 'dine_in' atau 'takeaway'.
  void setOrderType(String v) {
    orderType = v;
    notifyListeners();
  }

  /// Mengisi persen pajak dari pengaturan outlet, lalu memperbarui tampilan.
  void setTax(double persen) {
    taxPercent = persen;
    notifyListeners();
  }

  // Mengosongkan keranjang (dipanggil saat layar transaksi dibuka).
  void reset() {
    items.clear();
    discount = null;
    orderType = 'dine_in';
    tableNo = '';
    customerName = '';
  }
}
