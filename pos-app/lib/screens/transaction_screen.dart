import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../models/models.dart';
import '../providers/cart_provider.dart';
import '../providers/catalog_provider.dart';
import 'payment_screen.dart';

/// Layar Transaksi (rancangan: Gambar 3.11, form pertama).
class TransactionScreen extends StatefulWidget {
  const TransactionScreen({super.key});

  @override
  State<TransactionScreen> createState() => _TransactionScreenState();
}

class _TransactionScreenState extends State<TransactionScreen> {
  int? _kategori; // null = tampilkan semua kategori

  @override
  void initState() {
    super.initState();
    // Setelah layar tampil: kosongkan keranjang, lalu muat data menu dari server
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final catalog = context.read<CatalogProvider>();
      final cart = context.read<CartProvider>();
      cart.reset();
      await catalog.load();
      cart.setTax(catalog.taxPercent);
    });
  }

  /// Ringkasan sementara (pembayaran dibuat di langkah berikutnya).
  void _ringkasan(CartProvider cart) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ringkasan Pesanan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _baris('Subtotal', rupiah(cart.subtotal)),
            _baris('Diskon', '- ${rupiah(cart.discountAmount)}'),
            _baris('Pajak', rupiah(cart.tax)),
            const Divider(),
            _baris('TOTAL', rupiah(cart.total), tebal: true),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Widget _baris(String l, String n, {bool tebal = false}) {
    final gaya = TextStyle(
      fontWeight: tebal ? FontWeight.w700 : FontWeight.w400,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(l, style: gaya),
          Text(n, style: gaya),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogProvider>();
    final cart = context.watch<CartProvider>();
    final daftar = catalog.products
        .where((p) => _kategori == null || p.categoryId == _kategori)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Transaksi')),
      body: catalog.loading
          ? const Center(child: CircularProgressIndicator())
          : catalog.error != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(catalog.error!),
                  TextButton(
                    onPressed: catalog.load,
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Pilihan kategori
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _chip(
                            'Semua',
                            _kategori == null,
                            () => setState(() => _kategori = null),
                          ),
                          ...catalog.categories.map(
                            (k) => _chip(
                              k.name,
                              _kategori == k.id,
                              () => setState(() => _kategori = k.id),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Kartu menu, 2 kolom
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(), // gulir ikut ListView
                      itemCount: daftar.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            childAspectRatio: 1.35,
                          ),
                      itemBuilder: (_, i) => _MenuCard(daftar[i]),
                    ),
                    const SizedBox(height: 20),
                    // Jenis pesanan
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'dine_in', label: Text('Dine In')),
                        ButtonSegment(
                          value: 'takeaway',
                          label: Text('Takeaway'),
                        ),
                      ],
                      selected: {cart.orderType},
                      onSelectionChanged: (s) => cart.setOrderType(s.first),
                    ),
                    const SizedBox(height: 12),
                    if (cart.orderType == 'dine_in')
                      TextField(
                        onChanged: (v) => cart.tableNo = v,
                        decoration: const InputDecoration(
                          labelText: 'No. Meja',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    if (cart.orderType == 'dine_in') const SizedBox(height: 12),
                    TextField(
                      onChanged: (v) => cart.customerName = v,
                      decoration: const InputDecoration(
                        labelText: 'Nama Pemesan',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Pilihan diskon
                    const Text(
                      'Diskon',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        _chip(
                          'Tanpa diskon',
                          cart.discount == null,
                          () => cart.setDiscount(null),
                        ),
                        ...catalog.discounts.map(
                          (d) => _chip(
                            d.name,
                            cart.discount?.id == d.id,
                            () => cart.setDiscount(d),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
      // Bar bawah: jumlah item, total, dan tombol Bayar
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Colors.black12)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${cart.jumlahItem} item',
                      style: const TextStyle(color: Colors.black54),
                    ),
                    Text(
                      rupiah(cart.total),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton(
                onPressed: cart.kosong
                    ? null
                    : () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PaymentScreen())), // nonaktif kalau keranjang kosong
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 14,
                  ),
                  shape: const StadiumBorder(),
                ),
                child: const Text('Bayar'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, bool aktif, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      label: Text(label),
      selected: aktif,
      onSelected: (_) => onTap(),
    ),
  );
}

/// Kartu satu menu: nama, harga, sisa stok, dan tombol tambah/kurang.
class _MenuCard extends StatelessWidget {
  final Product p;
  const _MenuCard(this.p);

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final qty = cart.qtyOf(p.id);
    final habis = p.trackStock && p.stock <= 0;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              p.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            Text(rupiah(p.price)),
            if (p.trackStock)
              Text(
                'Stok ${p.stock}',
                style: const TextStyle(fontSize: 11, color: Colors.black54),
              ),
            const Spacer(),
            qty == 0
                ? SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: habis ? null : () => cart.tambah(p),
                      child: Text(habis ? 'Habis' : 'Tambah'),
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton.outlined(
                        onPressed: () => cart.kurang(p),
                        icon: const Icon(Icons.remove, size: 18),
                      ),
                      Text(
                        '$qty',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      IconButton.outlined(
                        onPressed: () => cart.tambah(p),
                        icon: const Icon(Icons.add, size: 18),
                      ),
                    ],
                  ),
          ],
        ),
      ),
    );
  }
}
