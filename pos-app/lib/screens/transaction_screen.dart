import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/catalog_provider.dart';
import '../theme/app_theme.dart';
import '../theme/motion.dart';
import 'order_detail_screen.dart';
import '../widgets/error_retry.dart';

/// Layar Transaksi: pilih menu. Tombol Bayar Sekarang tumbuh jadi Detail Pesanan.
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CartProvider>().reset();
      _muat();
    });
  }

  /// Memuat menu dari server lalu mengisi persen pajak keranjang.
  /// Dipakai juga oleh tombol "Coba lagi".
  Future<void> _muat() async {
    final catalog = context.read<CatalogProvider>();
    final cart = context.read<CartProvider>();
    await catalog.load();
    if (!mounted) return;
    cart.setTax(catalog.taxPercent); // pajak dari pengaturan outlet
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

  /// Isi hero navy: jumlah item, total (bergulir), tombol Bayar Sekarang.
  Widget _isiHero(CartProvider cart, VoidCallback open) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Baris atas: label "Total Pesanan", lalu chip jumlah item di kanannya
                Row(
                  children: [
                    const Text(
                      'Total Pesanan',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF3D6473),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: RollingText(
                        '${cart.jumlahItem} Item',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                RollingText(
                  rupiah(cart.total),
                  style: AppText.title.copyWith(
                    color: Colors.white,
                    fontSize: 28,
                  ),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  // nonaktif kalau keranjang kosong
                  onPressed: cart.kosong ? null : open,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    textStyle: const TextStyle(fontSize: 12),
                    // Saat kosong: putih transparan agar tetap terlihat di atas navy
                    disabledBackgroundColor: const Color(0x33FFFFFF),
                    disabledForegroundColor: Colors.white60,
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
              border: Border.all(color: AppColors.amber, width: 3),
            ),
            child: const Icon(Icons.shopping_bag_outlined, color: Colors.white),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogProvider>();
    final cart = context.watch<CartProvider>();
    final nama = context.watch<AuthProvider>().user?['name'] ?? '';

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                // Header: kembali, judul, nama shift
                Reveal(
                  index: 0,
                  child: Padding(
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
                              Text('Shift $nama', style: _kecil),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Hero: tumbuh menjadi layar Detail Pesanan saat Bayar Sekarang ditekan
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: Reveal(
                    index: 1,
                    child: SharedOpen(
                      warna: AppColors.navy,
                      tengah: AppColors.navy,
                      buka: (_) => const OrderDetailScreen(),
                      tutup: (c, open) => _isiHero(cart, open),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Isi: pencarian, kategori, grid menu
                Expanded(
                  child: catalog.loading
                      ? const Center(child: CircularProgressIndicator())
                      : catalog.error != null
                      ? ErrorRetry(pesan: catalog.error!, onRetry: _muat)
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                          children: [
                            Reveal(
                              index: 2,
                              child: TextField(
                                onChanged: (v) => setState(() => _cari = v),
                                decoration: InputDecoration(
                                  hintText: 'Cari menu...',
                                  prefixIcon: const Icon(
                                    Icons.search,
                                    size: 20,
                                  ),
                                  // Garis tipis 1px abu saat tidak fokus; navy saat fokus
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(99),
                                    borderSide: const BorderSide(
                                      color: AppColors.line,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(99),
                                    borderSide: const BorderSide(
                                      color: AppColors.line,
                                    ),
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
                            const SizedBox(height: 12),
                            Reveal(
                              index: 3,
                              child: SingleChildScrollView(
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
                            ),
                            const SizedBox(height: 12),
                            // Grid menu: item yang lolos filter meluncur ke slot baru
                            FlipGrid<Product>(
                              semua: catalog.products,
                              tampil: (p) =>
                                  (_kategori == null ||
                                      p.categoryId == _kategori) &&
                                  p.name.toLowerCase().contains(
                                    _cari.toLowerCase(),
                                  ),
                              kunci: (p) => p.id,
                              bangun: (p, i) => Reveal(
                                index: i,
                                child: _MenuCard(
                                  p,
                                  _ikon(p.categoryId, catalog),
                                ),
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

  /// Chip kategori: navy kalau dipilih, putih kalau tidak (berubah halus).
  Widget _chip(String label, bool aktif, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: SpringTap(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.masuk,
          curve: AppMotion.kurvaMasuk,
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

  /// Tombol bulat kecil untuk tambah / kurang (efek pegas saat ditekan).
  Widget _bulat(IconData i, VoidCallback? onTap) => SpringTap(
    skala: 0.88,
    child: InkWell(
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
    ),
  );

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final qty = cart.qtyOf(p.id);
    final habis = p.trackStock && p.stock <= 0;
    final aktif = qty > 0;
    return AnimatedContainer(
      duration: AppMotion.masuk,
      curve: AppMotion.kurvaMasuk,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: aktif ? AppColors.peach : Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      // Bingkai digambar DI ATAS isi, supaya sudut gambar tidak keluar garis
      foregroundDecoration: BoxDecoration(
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
                          errorBuilder: (_, _, _) => _ikonKategori,
                          cacheWidth: 400,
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
                // Tombol Tambah berubah halus menjadi stepper jumlah
                AnimatedSwitcher(
                  duration: AppMotion.masuk,
                  reverseDuration: AppMotion.keluar,
                  child: aktif
                      ? Row(
                          key: const ValueKey('qty'),
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _bulat(Icons.remove, () => cart.kurang(p)),
                            SlideNumber(
                              qty,
                              style: AppText.title.copyWith(fontSize: 15),
                            ),
                            _bulat(Icons.add, () => cart.tambah(p)),
                          ],
                        )
                      : SpringTap(
                          key: const ValueKey('tambah'),
                          child: InkWell(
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
