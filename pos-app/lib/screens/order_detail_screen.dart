import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../providers/cart_provider.dart';
import '../providers/catalog_provider.dart';
import '../theme/app_theme.dart';
import '../theme/motion.dart';
import '../widgets/app_toast.dart';
import 'payment_screen.dart';

const _kecil = TextStyle(fontSize: 12, color: AppColors.textSoft);

/// Layar Detail Pesanan: tumbuh dari hero Transaksi (shared element).
/// Wajib diisi dulu sebelum lanjut ke Pembayaran.
class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({super.key});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  final _meja = TextEditingController();
  final _nama = TextEditingController();
  bool _coba =
      false; // sudah pernah menekan Lanjut (tampilkan tanda kolom kosong)

  @override
  void initState() {
    super.initState();
    final cart = context.read<CartProvider>();
    _meja.text = cart.tableNo;
    _nama.text = cart.customerName;
  }

  @override
  void dispose() {
    _meja.dispose();
    _nama.dispose();
    super.dispose();
  }

  /// Validasi kolom lalu lanjut ke Pembayaran. Kosong = toast.
  void _lanjut() {
    final cart = context.read<CartProvider>();
    final dine = cart.orderType == 'dine_in';
    final mejaKosong = dine && _meja.text.trim().isEmpty;
    final namaKosong = _nama.text.trim().isEmpty;
    if (mejaKosong || namaKosong) {
      setState(() => _coba = true);
      tampilToast(
        context,
        judul: 'Lengkapi data pesanan',
        sub: mejaKosong && namaKosong
            ? 'Isi nomor meja dan nama pemesan.'
            : mejaKosong
            ? 'Isi nomor meja.'
            : 'Isi nama pemesan.',
        ikon: Icons.priority_high_rounded,
        warna: AppColors.error,
      );
      return;
    }
    cart.tableNo = dine ? _meja.text.trim() : '';
    cart.customerName = _nama.text.trim();
    Navigator.push(context, AppRoute(const PaymentScreen()));
  }

  /// Pil dua pilihan Dine In / Takeaway dengan penanda yang bergeser.
  Widget _jenis(CartProvider cart) {
    final dine = cart.orderType == 'dine_in';
    Widget label(String t, String nilai) => Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => cart.setOrderType(nilai),
        child: Container(
          height: 40,
          alignment: Alignment.center,
          child: Text(
            t,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: cart.orderType == nilai
                  ? AppColors.text
                  : AppColors.textSoft,
            ),
          ),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.field,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: AppMotion.masuk,
            curve: AppMotion.kurvaMasuk,
            alignment: dine ? Alignment.centerLeft : Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              child: Container(
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
          ),
          Row(
            children: [
              label('Dine In', 'dine_in'),
              label('Takeaway', 'takeaway'),
            ],
          ),
        ],
      ),
    );
  }

  /// Label kecil di atas kolom.
  Widget _label(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(t, style: _kecil),
  );

  /// Satu baris rincian (label kiri, angka bergulir kanan).
  Widget _baris(String l, String v, {bool tebal = false, Color? warna}) {
    final gaya = TextStyle(
      fontSize: tebal ? 16 : 14,
      fontWeight: tebal ? FontWeight.w700 : FontWeight.w400,
      color: warna ?? AppColors.text,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(l, style: gaya),
          RollingText(v, style: gaya),
        ],
      ),
    );
  }

  /// Satu pilihan diskon: navy kalau dipilih.
  Widget _pilihDiskon(String judul, bool aktif, VoidCallback onTap) =>
      SpringTap(
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: AppMotion.masuk,
            curve: AppMotion.kurvaMasuk,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: aktif ? AppColors.navy : AppColors.field,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              judul,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: aktif ? Colors.white : AppColors.text,
              ),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final katalog = context.watch<CatalogProvider>();
    final dine = cart.orderType == 'dine_in';
    final item = cart.items.values.toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Pesanan')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: MorphButton(
            state: MorphState.diam,
            label: 'Lanjut ke Pembayaran',
            ikon: Icons.arrow_forward,
            onPressed: _lanjut,
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Hero: sama dengan hero Transaksi (tidak di-Reveal agar terasa menyatu)
              Container(
                padding: const EdgeInsets.all(24),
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
                                child: RollingText(
                                  '${cart.jumlahItem} Item',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'Total Pesanan',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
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
                      child: const Icon(
                        Icons.shopping_bag_outlined,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Ringkasan item: baris mengalir 40ms per baris
              Reveal(
                index: 1,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pesanan',
                          style: AppText.title.copyWith(fontSize: 16),
                        ),
                        const SizedBox(height: 8),
                        for (var i = 0; i < item.length; i++)
                          Reveal(
                            key: ValueKey(item[i].product.id),
                            index: 2 + i,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${item[i].qty}× ${item[i].product.name}',
                                    ),
                                  ),
                                  Text(
                                    rupiah(item[i].product.price * item[i].qty),
                                    style: _kecil,
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Data pesanan: tipe, meja (hanya Dine In), nama pemesan
              Reveal(
                index: 3,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Tipe Pesanan'),
                        _jenis(cart),
                        // Kolom meja tumbuh / menyusut halus (layout animation)
                        AnimatedSize(
                          duration: AppMotion.masuk,
                          curve: AppMotion.kurvaMasuk,
                          alignment: Alignment.topCenter,
                          child: dine
                              ? Padding(
                                  padding: const EdgeInsets.only(top: 14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _label('No. Meja'),
                                      TextField(
                                        controller: _meja,
                                        onChanged: (_) => setState(() {}),
                                        decoration: InputDecoration(
                                          hintText: 'Contoh: 5',
                                          errorText:
                                              _coba && _meja.text.trim().isEmpty
                                              ? 'Wajib diisi'
                                              : null,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : const SizedBox(width: double.infinity),
                        ),
                        const SizedBox(height: 14),
                        _label('Nama Pemesan'),
                        TextField(
                          controller: _nama,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: 'Nama pelanggan',
                            errorText: _coba && _nama.text.trim().isEmpty
                                ? 'Wajib diisi'
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Diskon: deretan pilihan
              Reveal(
                index: 4,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Diskon'),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _pilihDiskon(
                              'Tanpa diskon',
                              cart.discount == null,
                              () => cart.setDiscount(null),
                            ),
                            for (final d in katalog.discounts)
                              _pilihDiskon(
                                '${d.name} · ${d.type == 'persen' ? '${d.value.toStringAsFixed(0)}%' : rupiah(d.value)}',
                                cart.discount?.id == d.id,
                                () => cart.setDiscount(d),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Rincian harga: angka bergulir saat diskon berganti
              Reveal(
                index: 5,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        _baris('Subtotal', rupiah(cart.subtotal)),
                        if (cart.discount != null)
                          _baris(
                            'Diskon ${cart.discount!.name}',
                            '- ${rupiah(cart.discountAmount)}',
                            warna: AppColors.orange,
                          ),
                        _baris(
                          'Pajak (${cart.taxPercent.toStringAsFixed(0)}%)',
                          rupiah(cart.tax),
                        ),
                        const Divider(height: 20, color: AppColors.line),
                        _baris('Total', rupiah(cart.total), tebal: true),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
