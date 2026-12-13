import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../providers/shift_provider.dart';

/// Layar Tutup Shift (rancangan: Gambar 3.12).
class CloseShiftScreen extends StatefulWidget {
  const CloseShiftScreen({super.key});

  @override
  State<CloseShiftScreen> createState() => _CloseShiftScreenState();
}

class _CloseShiftScreenState extends State<CloseShiftScreen> {
  final _kasAkhir = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Muat ulang angka penjualan terbaru dari server setiap layar ini dibuka
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<ShiftProvider>().load(),
    );
  }

  /// Dijalankan saat tombol Tutup Shift ditekan: konfirmasi dulu, lalu kirim ke server.
  Future<void> _tutup() async {
    if (_kasAkhir.text.isEmpty) {
      setState(() => _error = 'Kas akhir wajib diisi.');
      return;
    }
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tutup shift?'),
        content: const Text(
          'Shift yang sudah ditutup tidak bisa dibuka kembali.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Tutup Shift'),
          ),
        ],
      ),
    );
    if (yakin != true || !mounted) return;

    setState(() {
      _loading = true;
      _error = null;
    });
    final provider = context.read<ShiftProvider>();
    final pesan = await provider.close(angka(_kasAkhir.text));
    if (!mounted) return;
    if (pesan != null) {
      setState(() {
        _loading = false;
        _error = pesan;
      });
      return;
    }
    final hasil = provider.hasilTutup!;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Shift ditutup'),
        content: Text(
          '${hasil['message']}\nSelisih kas: ${rupiah(hasil['selisih'])}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<ShiftProvider>();
    // Selisih dihitung langsung: kas akhir (hitungan fisik) - kas seharusnya
    final selisih = angka(_kasAkhir.text) - s.expectedCash;
    return Scaffold(
      appBar: AppBar(title: const Text('Tutup Shift')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(24),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _baris('Kas Awal', rupiah(s.openingCash)),
                      _baris('Penjualan Tunai', rupiah(s.cashSales)),
                      const Divider(),
                      _baris(
                        'Kas Seharusnya',
                        rupiah(s.expectedCash),
                        tebal: true,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _kasAkhir,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) =>
                    setState(() {}), // hitung ulang selisih setiap mengetik
                decoration: const InputDecoration(
                  labelText: 'Kas Akhir (Hitungan Fisik)',
                  prefixText: 'Rp ',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Selisih Kas',
                  border: OutlineInputBorder(),
                ),
                child: Text(
                  _kasAkhir.text.isEmpty ? '-' : rupiah(selisih),
                  // merah = kurang, hijau = lebih
                  style: TextStyle(
                    color: selisih < 0 ? Colors.red : Colors.green.shade700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: Colors.red)),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _loading ? null : _tutup,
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
                    : const Text('Tutup Shift'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Satu baris label di kiri dan nilai di kanan
  Widget _baris(String label, String nilai, {bool tebal = false}) {
    final gaya = TextStyle(
      fontWeight: tebal ? FontWeight.w700 : FontWeight.w400,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: gaya),
          Text(nilai, style: gaya),
        ],
      ),
    );
  }
}
