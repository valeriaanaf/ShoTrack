import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../providers/auth_provider.dart';
import '../providers/shift_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/app_dialog.dart';

/// Layar Tutup Shift (desain Stitch).
class CloseShiftScreen extends StatefulWidget {
  const CloseShiftScreen({super.key});

  @override
  State<CloseShiftScreen> createState() => _CloseShiftScreenState();
}

class _CloseShiftScreenState extends State<CloseShiftScreen> {
  final _kasAkhir = TextEditingController();
  final _catatan = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Muat ulang angka penjualan terbaru dari server
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<ShiftProvider>().load(),
    );
  }

  @override
  void dispose() {
    _kasAkhir.dispose();
    _catatan.dispose();
    super.dispose();
  }

  /// Konfirmasi dulu, lalu kirim ke server.
  Future<void> _tutup() async {
    if (_kasAkhir.text.isEmpty) {
      setState(() => _error = 'Kas aktual wajib diisi.');
      return;
    }
    final yakin = await tampilDialog(
      context,
      ikon: Icons.lock_outline,
      judul: 'Tutup shift?',
      pesan: 'Shift yang sudah ditutup tidak bisa dibuka kembali.',
      tombol: 'Ya, Tutup',
      tombolBatal: 'Batal',
    );
    if (yakin != true || !mounted) return;

    setState(() {
      _loading = true;
      _error = null;
    });
    final provider = context.read<ShiftProvider>();
    final pesan = await provider.close(angka(_kasAkhir.text), _catatan.text);
    if (!mounted) return;
    if (pesan != null) {
      setState(() {
        _loading = false;
        _error = pesan;
      });
      return;
    }
    final hasil = provider.hasilTutup!;
    final sel = hasil['selisih'] as double;
    final rugi = sel < 0; // negatif = kas kurang
    await tampilDialog(
      context,
      ikon: Icons.check_rounded,
      ikonWarna: Colors.white,
      ikonLatar: const Color(0xFF1F6F4A),
      judul: 'Shift Ditutup',
      pesan: '${hasil['message']}',
      bisaDitutup: false,
      // Kotak selisih: merah muda = kurang, hijau muda = pas/lebih
      isi: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: rugi ? AppColors.errorBg : const Color(0xFFE3F2EA),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Selisih Kas',
              style: TextStyle(
                color: rugi ? const Color(0xFF7F1D1D) : const Color(0xFF1F6F4A),
              ),
            ),
            Text(
              '${rugi ? '- ' : ''}${rupiah(sel.abs())}',
              style: AppText.title.copyWith(
                fontSize: 16,
                color: rugi ? const Color(0xFF7F1D1D) : const Color(0xFF1F6F4A),
              ),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    Navigator.pop(context);
  }

  /// Label kecil di atas kolom input.
  Widget _label(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      t,
      style: const TextStyle(fontSize: 12, color: AppColors.textSoft),
    ),
  );

  /// Satu kolom di bagian bawah hero (label kecil + nilai).
  Widget _info(String label, String nilai) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
        Text(nilai, style: const TextStyle(color: Colors.white)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = context.watch<ShiftProvider>();
    final nama = context.watch<AuthProvider>().user?['name'] ?? '';
    // Selisih = kas aktual (hitungan fisik) - kas seharusnya
    final selisih = angka(_kasAkhir.text) - s.expectedCash;
    final kurang = selisih < 0;
    final isi = _kasAkhir.text.isNotEmpty;
    return Scaffold(
      appBar: AppBar(title: const Text('Tutup Shift')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: FilledButton(
            onPressed: _loading ? null : _tutup,
            child: _loading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.onAmber,
                    ),
                  )
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.lock_outline, size: 18),
                      SizedBox(width: 8),
                      Text('Konfirmasi Tutup Shift'),
                    ],
                  ),
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Kartu hero: kas seharusnya menurut sistem
              Container(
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
                        const Text(
                          'Kas Seharusnya (Sistem)',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.amber,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            'Shift $nama',
                            style: const TextStyle(
                              color: AppColors.onAmber,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      rupiah(s.expectedCash),
                      style: AppText.title.copyWith(
                        color: Colors.white,
                        fontSize: 28,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Divider(color: Color(0xFF3D6473), height: 1),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _info('Modal Awal', rupiah(s.openingCash)),
                        _info('Penjualan Tunai', rupiah(s.cashSales)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // QRIS masuk rekening, jadi tidak dihitung di kas laci
                    Row(
                      children: [
                        _info('QRIS (tidak masuk laci)', rupiah(s.qrisSales)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Kartu input kas aktual, selisih, catatan
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label('Kas Aktual di Laci (Rp)'),
                      TextField(
                        controller: _kasAkhir,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onChanged: (_) =>
                            setState(() {}), // hitung ulang selisih
                        style: AppText.title.copyWith(fontSize: 18),
                        decoration: const InputDecoration(prefixText: 'Rp '),
                      ),
                      const SizedBox(height: 14),
                      // Selisih: merah muda = kurang, hijau muda = pas/lebih
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: !isi || kurang
                              ? AppColors.errorBg
                              : const Color(0xFFE3F2EA),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Selisih Kas',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: !isi || kurang
                                    ? const Color(0xFF7F1D1D)
                                    : const Color(0xFF1F6F4A),
                              ),
                            ),
                            Text(
                              !isi
                                  ? '-'
                                  : '${kurang ? '- ' : ''}${rupiah(selisih.abs())}',
                              style: AppText.title.copyWith(
                                fontSize: 16,
                                color: !isi || kurang
                                    ? const Color(0xFF7F1D1D)
                                    : const Color(0xFF1F6F4A),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      _label('Catatan Penutupan'),
                      TextField(
                        controller: _catatan,
                        maxLength: 255,
                        decoration: const InputDecoration(
                          hintText: 'Opsional, contoh: uang receh kurang',
                          counterText: '',
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 14),
                        Text(
                          _error!,
                          style: const TextStyle(color: AppColors.error),
                        ),
                      ],
                    ],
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
