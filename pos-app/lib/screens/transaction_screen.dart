import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/catalog_provider.dart';
import '../theme/app_theme.dart';
import 'payment_screen.dart';

/// Layar Transaksi (desain Stitch): hero total + daftar menu 2 kolom.
class TransactionScreen extends StatefulWidget {
  const TransactionScreen({super.key});

  @override
  State<TransactionScreen> createState() => _TransactionScreenState();
}

class _TransactionScreenState extends State<TransactionScreen> {
  int? _kategori; // null = semua kategori
  String _cari = ''; // kata kunci pencarian menu

  @override
  void initState() {
    super.initState();
    // Kosongkan keranjang, lalu muat menu dari server
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final catalog = context.read<CatalogProvider>();
      final cart = context.read<CartProvider>();
      cart.reset();
      await catalog.load();
      cart.setTax(catalog.taxPercent);
    });
  }

  /// Ikon pengganti gambar menu, berdasarkan nama kategori.
  IconData _ikon(int categoryId, CatalogProvider c) {
    final nama =
        c.categories
            .where((k) => k.id == categoryId)
            .map((k) => k.name.toLowerCase())
            .firstOrNull ??
        '';
    if (nama.contains('non')) return Icons.local_drink_outlined;
    if (nama.contains('kopi') || nama.contains('coffee')) {
      return Icons.local_cafe_outlined;
    }
    return Icons.restaurant_outlined;
  }

  /// Sheet untuk mengisi nomor meja dan nama pemesan.
  void _sheetPesanan() {
    final cart = context.read<CartProvider>();
    final meja = TextEditingController(text: cart.tableNo);
    final nama = TextEditingController(text: cart.customerName);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true, // naik mengikuti keyboard
      showDragHandle: true,
      backgroundColor: Colors.white,
      constraints: const BoxConstraints(maxWidth: 480),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          16 + MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Detail Pesanan', style: AppText.title.copyWith(fontSize: 18)),
            const SizedBox(height: 14),
            if (cart.orderType == 'dine_in') ...[
              const Text('No. Meja', style: _kecil),
              const SizedBox(height: 6),
              TextField(controller: meja),
              const SizedBox(height: 12),
            ],
            const Text('Nama Pemesan', style: _kecil),
            const SizedBox(height: 6),
            TextField(controller: nama),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                setState(() {
                  cart.tableNo = meja.text.trim();
                  cart.customerName = nama.text.trim();
                });
                Navigator.pop(ctx);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  /// Sheet pilihan diskon.
  void _sheetDiskon() {
    final cart = context.read<CartProvider>();
    final katalog = context.read<CatalogProvider>();
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      constraints: const BoxConstraints(maxWidth: 480),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Pilih Diskon', style: AppText.title.copyWith(fontSize: 18)),
              const SizedBox(height: 10),
              _opsi(
                ctx,
                'Tanpa diskon',
                null,
                cart.discount == null,
                () => cart.setDiscount(null),
              ),
              for (final d in katalog.discounts)
                _opsi(
                  ctx,
                  d.name,
                  d.type == 'persen'
                      ? '${d.value.toStringAsFixed(0)}%'
                      : rupiah(d.value),
                  cart.discount?.id == d.id,
                  () => cart.setDiscount(d),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Satu baris pilihan diskon dengan tanda centang.
  Widget _opsi(
    BuildContext ctx,
    String judul,
    String? sub,
    bool aktif,
    VoidCallback pilih,
  ) {
    return InkWell(
      onTap: () {
        pilih();
        Navigator.pop(ctx);
      },
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(judul, style: AppText.title.copyWith(fontSize: 15)),
                  if (sub != null) Text(sub, style: _kecil),
                ],
              ),
            ),
            Icon(
              aktif ? Icons.check_circle : Icons.circle_outlined,
              color: aktif ? AppColors.navy : AppColors.line,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogProvider>();
    final cart = context.watch<CartProvider>();
    final nama = context.watch<AuthProvider>().user?['name'] ?? '';
    final daftar = catalog.products
        .where((p) => _kategori == null || p.categoryId == _kategori)
        .where((p) => p.name.toLowerCase().contains(_cari.toLowerCase()))
        .toList();

    // Baris info di bawah judul: Shift Rina · Meja 5 · Andi
    final info = [
      'Shift $nama',
      if (cart.orderType == 'dine_in' && cart.tableNo.isNotEmpty)
        'Meja ${cart.tableNo}',
      if (cart.customerName.isNotEmpty) cart.customerName,
    ].join(' · ');
    final jenis = cart.orderType == 'dine_in'
        ? (cart.tableNo.isNotEmpty
              ? 'Dine In · Meja ${cart.tableNo}'
              : 'Dine In')
        : 'Takeaway';

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                // Header: kembali, judul, chip diskon
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text.rich(
                              TextSpan(
                                style: AppText.title.copyWith(fontSize: 22),
                                children: const [
                                  TextSpan(text: 'Kasir '),
                                  TextSpan(
                                    text: 'ShoTrack',
                                    style: TextStyle(color: AppColors.orange),
                                  ),
                                ],
                              ),
                            ),
                            // Ketuk untuk mengisi meja dan nama pemesan
                            InkWell(
                              onTap: _sheetPesanan,
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      info,
                                      overflow: TextOverflow.ellipsis,
                                      style: _kecil,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.edit_outlined,
                                    size: 13,
                                    color: AppColors.textSoft,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: _sheetDiskon,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.peach,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.sell_outlined,
                                size: 14,
                                color: AppColors.navy,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                cart.discount?.name ?? 'Diskon',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.navy,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Hero: jumlah item, total, tombol bayar
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.navy,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF3D6473),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      '${cart.jumlahItem} Item',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    jenis,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                rupiah(cart.total),
                                style: AppText.title.copyWith(
                                  color: Colors.white,
                                  fontSize: 28,
                                ),
                              ),
                              const SizedBox(height: 10),
                              FilledButton(
                                // nonaktif kalau keranjang kosong
                                onPressed: cart.kosong
                                    ? null
                                    : () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => const PaymentScreen(),
                                        ),
                                      ),
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(0, 38),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  textStyle: const TextStyle(fontSize: 12),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text('Bayar Sekarang'),
                                    SizedBox(width: 6),
                                    Icon(Icons.arrow_forward, size: 14),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.amber,
                              width: 3,
                            ),
                          ),
                          child: const Icon(
                            Icons.shopping_bag_outlined,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Isi: pencarian, kategori, grid menu
                Expanded(
                  child: catalog.loading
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
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    onChanged: (v) => setState(() => _cari = v),
                                    decoration: InputDecoration(
                                      hintText: 'Cari menu...',
                                      prefixIcon: const Icon(
                                        Icons.search,
                                        size: 20,
                                      ),
                                      isDense: true,
                                      fillColor: Colors.white,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(99),
                                        borderSide: BorderSide.none,
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(99),
                                        borderSide: const BorderSide(
                                          color: AppColors.navy,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                _jenisPesanan(cart),
                              ],
                            ),
                            const SizedBox(height: 12),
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
                            GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: daftar.length,
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    mainAxisSpacing: 12,
                                    crossAxisSpacing: 12,
                                    childAspectRatio: 0.78,
                                  ),
                              itemBuilder: (_, i) => _MenuCard(
                                daftar[i],
                                _ikon(daftar[i].categoryId, catalog),
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Pil dua pilihan: Dine In / Takeaway.
  Widget _jenisPesanan(CartProvider cart) {
    Widget opsi(String label, String nilai) {
      final aktif = cart.orderType == nilai;
      return GestureDetector(
        onTap: () => cart.setOrderType(nilai),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: aktif ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: aktif ? FontWeight.w600 : FontWeight.w400,
              color: aktif ? AppColors.text : AppColors.textSoft,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.field,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        children: [opsi('Dine In', 'dine_in'), opsi('Takeaway', 'takeaway')],
      ),
    );
  }

  /// Chip kategori: navy kalau dipilih, putih kalau tidak.
  Widget _chip(String label, bool aktif, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: aktif ? AppColors.navy : Colors.white,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: aktif ? Colors.white : AppColors.text,
          ),
        ),
      ),
    ),
  );
}

const _kecil = TextStyle(fontSize: 12, color: AppColors.textSoft);

/// Kartu satu menu: gambar (atau ikon), stok, nama, harga, tombol tambah / jumlah.
class _MenuCard extends StatelessWidget {
  final Product p;
  final IconData ikon;
  const _MenuCard(this.p, this.ikon);

  /// Ikon kategori, dipakai kalau menu belum punya gambar atau gagal dimuat.
  Widget get _ikonKategori =>
      Icon(ikon, size: 40, color: const Color(0x801B4353));

  /// Tombol bulat kecil untuk tambah / kurang.
  Widget _bulat(IconData i, VoidCallback? onTap) => InkWell(
    customBorder: const CircleBorder(),
    onTap: onTap,
    child: Container(
      width: 32,
      height: 32,
      decoration: const BoxDecoration(
        color: AppColors.navy,
        shape: BoxShape.circle,
      ),
      child: Icon(i, size: 16, color: Colors.white),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final qty = cart.qtyOf(p.id);
    final habis = p.trackStock && p.stock <= 0;
    final aktif = qty > 0;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: aktif ? AppColors.peach : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: aktif ? AppColors.navy : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Container(
                  color: aktif ? const Color(0xFFF9DFC9) : AppColors.field,
                  child: p.imageUrl == null
                      ? _ikonKategori
                      : Image.network(
                          p.imageUrl!,
                          fit: BoxFit.cover,
                          // Gambar gagal dimuat: kembali ke ikon kategori
                          errorBuilder: (_, __, ___) => _ikonKategori,
                        ),
                ),
                if (p.trackStock)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        'Stok ${p.stock}',
                        style: const TextStyle(fontSize: 10),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.title.copyWith(fontSize: 14),
                ),
                Text(rupiah(p.price), style: _kecil),
                const SizedBox(height: 8),
                aktif
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _bulat(Icons.remove, () => cart.kurang(p)),
                          Text(
                            '$qty',
                            style: AppText.title.copyWith(fontSize: 15),
                          ),
                          _bulat(Icons.add, () => cart.tambah(p)),
                        ],
                      )
                    : InkWell(
                        onTap: habis ? null : () => cart.tambah(p),
                        borderRadius: BorderRadius.circular(99),
                        child: Container(
                          height: 32,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.field,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            habis ? 'Habis' : '+ Tambah',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: habis
                                  ? AppColors.textSoft
                                  : AppColors.navy,
                            ),
                          ),
                        ),
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
