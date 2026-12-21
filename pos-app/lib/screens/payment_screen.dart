import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../providers/cart_provider.dart';
import '../providers/catalog_provider.dart';
import '../theme/app_theme.dart';
import '../theme/motion.dart';
import '../widgets/app_dialog.dart';
import '../widgets/app_toast.dart';
import 'receipt_screen.dart';

/// Layar Pembayaran (desain Stitch): hero total, tab Tunai / QRIS beranimasi.
class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final _bayar = TextEditingController();
  String _pilih = 'tunai'; // 'tunai' | 'qris'
  int _arah = 1; // arah geser konten: 1 menuju QRIS, -1 menuju Tunai
  MorphState _morph = MorphState.diam; // tombol konfirmasi
  String? _error;

  double get bayar => angka(_bayar.text);

  @override
  void dispose() {
    _bayar.dispose();
    super.dispose();
  }

  /// Mengisi kolom uang dibayar dari tombol cepat.
  void _isi(double nilai) =>
      setState(() => _bayar.text = nilai.toStringAsFixed(0));

  /// Dijalankan saat Konfirmasi Pembayaran ditekan.
  Future<void> _konfirmasi(bool qrisAda) async {
    if (_morph != MorphState.diam) return; // abaikan tekan ganda
    final cart = context.read<CartProvider>();
    final qris = _pilih == 'qris';
    final total = cart.total;

    if (qris) {
      // Tombol terlihat buram saat QRIS belum diatur, tapi tetap bisa ditekan
      if (!qrisAda) {
        tampilToast(
          context,
          judul: 'QRIS belum ditambahkan',
          sub: 'Minta admin mengunggah QRIS di Pengaturan Outlet.',
          ikon: Icons.priority_high_rounded,
          warna: AppColors.error,
        );
        return;
      }
      final ok = await tampilDialog(
        context,
        ikon: Icons.qr_code_2,
        judul: 'Pembayaran sudah diterima?',
        pesan:
            'Pastikan dana QRIS sebesar ${rupiah(total)} sudah masuk sebelum melanjutkan ke struk.',
        tombol: 'Ya, Sudah',
        tombolBatal: 'Belum',
      );
      if (ok != true || !mounted) return;
    } else if (bayar < total) {
      setState(() => _error = 'Uang yang dibayar kurang dari total.');
      return;
    }

    setState(() {
      _morph = MorphState.proses; // tombol menyusut jadi spinner
      _error = null;
    });
    final (data, error) = await cart.kirim(bayar, _pilih);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _morph = MorphState.diam;
        _error = error;
      });
      return;
    }
    setState(() => _morph = MorphState.sukses); // centang hijau
    await Future.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;

    // Dialog sukses: nomor struk (+ kembalian untuk tunai)
    final trx = Map<String, dynamic>.from(data!['transaction']);
    final kembali = double.tryParse('${trx['change_amount']}') ?? 0;
    await tampilDialog(
      context,
      ikon: Icons.check_rounded,
      ikonWarna: Colors.white,
      ikonLatar: const Color(0xFF1F6F4A),
      judul: 'Pembayaran Berhasil',
      pesan: '${trx['invoice_no']}',
      bisaDitutup: false,
      tombol: 'Lihat Struk',
      isi: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.peach,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              qris ? 'Metode' : 'Kembalian',
              style: const TextStyle(color: AppColors.navy),
            ),
            Text(
              qris ? 'QRIS' : rupiah(kembali),
              style: AppText.title.copyWith(
                fontSize: 16,
                color: AppColors.navy,
              ),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    // Ganti layar transaksi dan pembayaran dengan struk
    Navigator.pushAndRemoveUntil(
      context,
      AppRoute(ReceiptScreen(data: data)),
      (route) => route.isFirst,
    );
  }

  /// Satu baris rincian di hero (label kiri, angka berhitung kanan).
  Widget _hRow(String l, String v, {Color? warna}) {
    final gaya = TextStyle(color: warna ?? Colors.white70, fontSize: 14);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(l, style: gaya),
          RollingText(v, style: gaya.copyWith(color: warna ?? Colors.white)),
        ],
      ),
    );
  }

  /// Kartu hero navy. Mode QRIS: ringkas + chip QRIS. Mode Tunai: lengkap.
  Widget _hero(CartProvider cart, bool qris) {
    final nama = cart.customerName.isEmpty ? '' : ' · ${cart.customerName}';
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.navy,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Total Pembayaran$nama',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ),
              // Chip QRIS membesar saat muncul, mengecil saat hilang
              AnimatedSwitcher(
                duration: AppMotion.masuk,
                reverseDuration: AppMotion.keluar,
                transitionBuilder: (c, a) => ScaleTransition(
                  scale: a,
                  child: FadeTransition(opacity: a, child: c),
                ),
                child: qris
                    ? Container(
                        key: const ValueKey('chip-qris'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.amber,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: const Text(
                          'QRIS',
                          style: TextStyle(
                            color: AppColors.onAmber,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      )
                    : const SizedBox(key: ValueKey('tanpa-chip'), height: 20),
              ),
            ],
          ),
          const SizedBox(height: 8),
          RollingText(
            rupiah(cart.total),
            style: AppText.title.copyWith(color: Colors.white, fontSize: 28),
          ),
          // Rincian menyusut saat pindah ke QRIS, tumbuh lagi saat kembali ke Tunai
          AnimatedSize(
            duration: AppMotion.layout,
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: qris
                ? const SizedBox(width: double.infinity)
                : Column(
                    children: [
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Divider(color: Color(0xFF3D6473), height: 1),
                      ),
                      _hRow(
                        'Subtotal (${cart.jumlahItem} Item)',
                        rupiah(cart.subtotal),
                      ),
                      if (cart.discount != null)
                        _hRow(
                          'Diskon ${cart.discount!.name}',
                          '- ${rupiah(cart.discountAmount)}',
                          warna: AppColors.amber,
                        ),
                      _hRow(
                        'Pajak Restoran (${cart.taxPercent.toStringAsFixed(0)}%)',
                        rupiah(cart.tax),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  /// Pil dua pilihan: penanda putih meluncur ke sisi yang dipilih.
  Widget _tab() {
    Widget label(String t, String nilai) => Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() {
          _arah = nilai == 'qris' ? 1 : -1;
          _pilih = nilai;
          _error = null;
        }),
        child: Container(
          height: 40,
          alignment: Alignment.center,
          child: AnimatedDefaultTextStyle(
            duration: AppMotion.status,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _pilih == nilai ? AppColors.text : AppColors.textSoft,
            ),
            child: Text(t),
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
            duration: AppMotion.layout,
            curve: AppMotion.kurvaPegas,
            alignment: _pilih == 'tunai'
                ? Alignment.centerLeft
                : Alignment.centerRight,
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
          Row(children: [label('Tunai', 'tunai'), label('QRIS', 'qris')]),
        ],
      ),
    );
  }

  /// Tombol uang cepat: navy kalau nilainya sama dengan isian.
  Widget _cepat(String label, double nilai) {
    final aktif = _bayar.text.isNotEmpty && bayar == nilai;
    return SpringTap(
      child: GestureDetector(
        onTap: () => _isi(nilai),
        child: AnimatedContainer(
          duration: AppMotion.status,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: aktif ? AppColors.navy : AppColors.field,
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

  /// Pesan error yang tumbuh halus.
  Widget _pesanError() => AnimatedSize(
    duration: AppMotion.layout,
    curve: Curves.easeOutCubic,
    alignment: Alignment.topCenter,
    child: _error == null
        ? const SizedBox(width: double.infinity)
        : Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              _error!,
              style: const TextStyle(color: AppColors.error),
            ),
          ),
  );

  /// Kartu input tunai: uang dibayar, tombol cepat, kembalian.
  Widget _kartuTunai(CartProvider cart) {
    final kembali = bayar - cart.total;
    final kurang = _bayar.text.isNotEmpty && kembali < 0;
    final warnaTeks = kurang ? const Color(0xFF7F1D1D) : AppColors.navy;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Uang Dibayar',
              style: TextStyle(fontSize: 12, color: AppColors.textSoft),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _bayar,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (_) => setState(() => _error = null), // hitung ulang
              style: AppText.title.copyWith(fontSize: 18),
              decoration: const InputDecoration(prefixText: 'Rp '),
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 4,
              children: [
                _cepat('Uang Pas', cart.total),
                for (final n in [50000, 75000, 100000, 150000, 200000])
                  _cepat(rupiah(n), n.toDouble()),
              ],
            ),
            const SizedBox(height: 14),
            // Kembalian (peach) atau kekurangan (merah muda), warna berubah halus
            AnimatedContainer(
              duration: AppMotion.layout,
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: kurang ? AppColors.errorBg : AppColors.peach,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    kurang ? 'Kurang' : 'Kembalian',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: warnaTeks,
                    ),
                  ),
                  _bayar.text.isEmpty
                      ? Text(
                          '-',
                          style: AppText.title.copyWith(
                            fontSize: 18,
                            color: warnaTeks,
                          ),
                        )
                      : RollingText(
                          rupiah(kembali.abs()),
                          style: AppText.title.copyWith(
                            fontSize: 18,
                            color: warnaTeks,
                          ),
                        ),
                ],
              ),
            ),
            _pesanError(),
          ],
        ),
      ),
    );
  }

  /// Kartu QRIS: gambar dari pengaturan outlet, atau pesan belum diatur.
  Widget _kartuQris(CartProvider cart, String outlet, String? url) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Scan QRIS', style: AppText.title.copyWith(fontSize: 16)),
            Text(
              '$outlet · ShoTrack',
              style: const TextStyle(fontSize: 11, color: AppColors.textSoft),
            ),
            const SizedBox(height: 14),
            if (url == null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.errorBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.qr_code_2,
                      size: 28,
                      color: Color(0xFF7F1D1D),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'QRIS belum diatur admin',
                      style: AppText.title.copyWith(
                        fontSize: 16,
                        color: const Color(0xFF7F1D1D),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Minta admin mengunggah gambar QRIS di menu Pengaturan Outlet.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF7F1D1D)),
                    ),
                  ],
                ),
              )
            else ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.bg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 208,
                      height: 208,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Image.network(
                        url,
                        fit: BoxFit.contain,
                        // Gambar memudar masuk setelah selesai dimuat
                        frameBuilder: (ctx, child, frame, sync) =>
                            AnimatedOpacity(
                              opacity: frame == null ? 0 : 1,
                              duration: AppMotion.layout,
                              child: child,
                            ),
                        errorBuilder: (_, _, _) => const Center(
                          child: Text(
                            'Gambar QRIS gagal dimuat',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.textSoft),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Nominal tepat ${rupiah(cart.total)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSoft,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.peach,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Tunjukkan ke pelanggan untuk scan',
                      style: TextStyle(fontSize: 12, color: AppColors.navy),
                    ),
                    Icon(
                      Icons.qr_code_scanner,
                      size: 18,
                      color: AppColors.navy,
                    ),
                  ],
                ),
              ),
            ],
            _pesanError(),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final store = context.watch<CatalogProvider>().store;
    final url = store?['qris_url'] as String?;
    final outlet = '${store?['store_name'] ?? '28 Coffee'}';
    final qris = _pilih == 'qris';
    final redup = qris && url == null; // QRIS belum diatur: tombol buram

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pembayaran'),
        actions: [
          if (cart.orderType == 'dine_in' && cart.tableNo.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.peach,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    'Meja ${cart.tableNo}',
                    style: const TextStyle(fontSize: 11, color: AppColors.navy),
                  ),
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: MorphButton(
            state: _morph,
            label: 'Konfirmasi Pembayaran',
            ikon: Icons.check_circle_outline,
            redup: redup,
            // Tetap bisa ditekan agar muncul toast "QRIS belum ditambahkan"
            onPressed: () => _konfirmasi(url != null),
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Reveal(index: 0, child: _hero(cart, qris)),
              const SizedBox(height: 16),
              Reveal(
                index: 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Metode Pembayaran',
                      style: TextStyle(fontSize: 12, color: AppColors.textSoft),
                    ),
                    const SizedBox(height: 8),
                    _tab(),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Reveal(
                index: 2,
                // Konten bertukar: yang lama geser keluar, yang baru geser masuk
                child: AnimatedSize(
                  duration: AppMotion.layout,
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: AnimatedSwitcher(
                    duration: AppMotion.layout,
                    reverseDuration: AppMotion.keluar,
                    // Konten lama dilepas dari ukuran agar tinggi hanya mengikuti yang baru
                    layoutBuilder: (current, previous) => Stack(
                      alignment: Alignment.topCenter,
                      children: [
                        for (final p in previous)
                          Positioned(top: 0, left: 0, right: 0, child: p),
                        if (current != null) current,
                      ],
                    ),
                    transitionBuilder: (child, anim) {
                      final masuk = child.key == ValueKey(_pilih);
                      final dx = (masuk ? 1 : -1) * _arah * 0.06;
                      return FadeTransition(
                        opacity: anim,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: Offset(dx, 0),
                            end: Offset.zero,
                          ).animate(anim),
                          child: child,
                        ),
                      );
                    },
                    child: KeyedSubtree(
                      key: ValueKey(_pilih),
                      child: qris
                          ? _kartuQris(cart, outlet, url)
                          : _kartuTunai(cart),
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
