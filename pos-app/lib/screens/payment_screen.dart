import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../providers/cart_provider.dart';
import 'receipt_screen.dart';

/// Layar Pembayaran (rancangan: Gambar 3.11, form kedua).
class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final _bayar = TextEditingController();
  bool _loading = false;
  String? _error;

  double get bayar => angka(_bayar.text);

  /// Mengisi kolom uang dibayar dari tombol cepat.
  void _isi(double nilai) =>
      setState(() => _bayar.text = nilai.toStringAsFixed(0));

  /// Dijalankan saat Konfirmasi Pembayaran ditekan.
  Future<void> _konfirmasi() async {
    final cart = context.read<CartProvider>();
    if (bayar < cart.total) {
      setState(() => _error = 'Uang yang dibayar kurang dari total.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    final (data, error) = await cart.kirim(bayar, 'tunai');
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _loading = false;
        _error = error;
      });
      return;
    }
    // Ganti layar transaksi dan pembayaran dengan struk; "Selesai" kembali ke menu utama
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => ReceiptScreen(data: data!)),
      (route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final kembali = bayar - cart.total;
    return Scaffold(
      appBar: AppBar(title: const Text('Pembayaran')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _baris('Subtotal', rupiah(cart.subtotal)),
                      if (cart.discount != null)
                        _baris(
                          'Diskon ${cart.discount!.name}',
                          '- ${rupiah(cart.discountAmount)}',
                        ),
                      _baris('Pajak', rupiah(cart.tax)),
                      const Divider(),
                      _baris('TOTAL', rupiah(cart.total), tebal: true),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                initialValue: 'Tunai',
                enabled:
                    false, // metode pembayaran hanya tunai (batasan sistem)
                decoration: const InputDecoration(
                  labelText: 'Metode Pembayaran',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _bayar,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) =>
                    setState(() {}), // hitung ulang kembalian setiap mengetik
                decoration: const InputDecoration(
                  labelText: 'Uang Dibayar',
                  prefixText: 'Rp ',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              // Tombol cepat: uang pas dan pecahan umum
              Wrap(
                spacing: 8,
                children: [
                  ActionChip(
                    label: const Text('Uang Pas'),
                    onPressed: () => _isi(cart.total),
                  ),
                  for (final n in [50000, 100000, 200000])
                    ActionChip(
                      label: Text(rupiah(n)),
                      onPressed: () => _isi(n.toDouble()),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Kembalian',
                  border: OutlineInputBorder(),
                ),
                child: Text(
                  _bayar.text.isEmpty
                      ? '-'
                      : kembali >= 0
                      ? rupiah(kembali)
                      : 'Uang kurang ${rupiah(-kembali)}',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: kembali < 0 && _bayar.text.isNotEmpty
                        ? Colors.red
                        : null,
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: Colors.red)),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _loading ? null : _konfirmasi,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: const StadiumBorder(),
                ),
                child: _loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Konfirmasi Pembayaran'),
              ),
            ],
          ),
        ),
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
}
