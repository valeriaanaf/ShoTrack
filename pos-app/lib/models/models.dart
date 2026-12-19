/// Model data yang diterima dari API.
class Category {
  final int id;
  final String name;
  Category({required this.id, required this.name});

  factory Category.fromJson(Map<String, dynamic> j) =>
      Category(id: j['id'], name: j['name']);
}

class Product {
  final int id;
  final String code, name;
  final double price;
  final int categoryId;
  final bool trackStock; // true = stok dihitung (menu makanan)
  final int stock;
  final int minStock; // batas stok menipis (kolom min_stock)
  final String? imageUrl;

  Product({
    required this.id,
    required this.code,
    required this.name,
    required this.price,
    required this.categoryId,
    required this.trackStock,
    required this.stock,
    required this.minStock,
    required this.imageUrl,
  });

  factory Product.fromJson(Map<String, dynamic> j) => Product(
    id: j['id'],
    code: j['code'],
    name: j['name'],
    price: double.parse('${j['price']}'), // server mengirim "25000.00" (teks)
    categoryId: j['category_id'],
    trackStock: j['track_stock'] == true,
    stock: j['stock'],
    // di Product.fromJson tambahkan:
    minStock: j['min_stock'] ?? 0,
    imageUrl: j['image_url'],
  );
}

class Discount {
  final int id;
  final String name, type; // type: 'persen' atau 'nominal'
  final double value;

  Discount({
    required this.id,
    required this.name,
    required this.type,
    required this.value,
  });

  factory Discount.fromJson(Map<String, dynamic> j) => Discount(
    id: j['id'],
    name: j['name'],
    type: j['type'],
    value: double.parse('${j['value']}'),
  );

  /// Besar potongan untuk subtotal tertentu (rumus sama dengan di server).
  double potongan(double subtotal) {
    if (type == 'persen') return (subtotal * value / 100).roundToDouble();
    return value < subtotal
        ? value
        : subtotal; // nominal tidak boleh melebihi subtotal
  }
}
