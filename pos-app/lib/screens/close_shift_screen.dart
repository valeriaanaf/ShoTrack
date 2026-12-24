import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../providers/auth_provider.dart';
import '../providers/shift_provider.dart';
import '../theme/app_theme.dart';
import '../theme/motion.dart';
import '../widgets/app_dialog.dart';

/// Layar Tutup Shift (desain Stitch): kas berhitung, nominal cepat, tombol morph.
class CloseShiftScreen extends StatefulWidget {
  const CloseShiftScreen({super.key});

  @override
  State<CloseShiftScreen> createState() => _CloseShiftScreenState();
}

class _CloseShiftScreenState extends State<CloseShiftScreen> {
  final _kasAkhir = TextEditingController();
  final _catatan = TextEditingController();
  MorphState _morph = MorphState.diam; // tombol: diam, proses, sukses
  String? _error;
  // Angka hero dibekukan saat proses tutup, karena provider mengosongkan data
  // shift setelah ditutup (kalau tidak, angka turun ke Rp 0 saat animasi sukses)
  Map<String, double>? _beku;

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

  /// Konfirmasi dulu, lalu morph (spinner, centang), lalu dialog hasil.
  Future<void> _tutup() async {
    if (_morph != MorphState.diam) return; // abaikan tekan ganda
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

    final provider = context.read<ShiftProvider>();
    // Bekukan angka hero sebelum data shift dikosongkan provider
    _beku = {
      'exp': provider.expectedCash,
      'awal': provider.openingCash,
      'tunai': provider.cashSales,
      'qris': provider.qrisSales,
    };
    setState(() {
      _morph = MorphState.proses; // tombol menyusut jadi spinner
      _error = null;
    });
    final pesan = await provider.close(angka(_kasAkhir.text), _catatan.text);
    if (!mounted) return;
    if (pesan != null) {
      setState(() {
        _beku = null; // gagal: pakai angka asli lagi
        _morph = MorphState.diam;
        _error = pesan;
      });
      return;
    }
    setState(() => _morph = MorphState.sukses); // centang hijau
    await Future.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;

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

  /// Satu kolom di bagian bawah hero (label kecil + angka bergulir).
  Widget _info(String label, String nilai) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
        RollingText(nilai, style: const TextStyle(color: Colors.white)),
      ],
    ),
  );

  /// Tombol nominal cepat: navy kalau nilainya sama dengan isian.
  Widget _chip(int n) {
    final aktif = angka(_kasAkhir.text) == n;
    return Expanded(
      child: SpringTap(
        child: GestureDetector(
          onTap: () => setState(() {
            _kasAkhir.text = '$n'; // isi kolom kas aktual
            _error = null;
          }),
          child: AnimatedContainer(
            duration: AppMotion.status,
            padding: const EdgeInsets.symmetric(vertical: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: aktif ? AppColors.navy : AppColors.peach,
              borderRadius: BorderRadius.circular(99),
            ),
            // FittedBox: "Rp 1.000.000" tetap muat di lebar sempit
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                rupiah(n),
                style: TextStyle(
                  color: aktif ? Colors.white : AppColors.navy,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<ShiftProvider>();
    final nama = context.watch<AuthProvider>().user?['name'] ?? '';
    // Pakai angka beku saat proses tutup, angka asli di luar itu
    double v(String k, double live) => _beku?[k] ?? live;
    final kas = v('exp', s.expectedCash);
    // Selisih = kas aktual (hitungan fisik) - kas seharusnya
    final selisih = angka(_kasAkhir.text) - kas;
    final kurang = selisih < 0;
    final isi = _kasAkhir.text.isNotEmpty;
    final warnaSel = !isi || kurang
        ? const Color(0xFF7F1D1D)
        : const Color(0xFF1F6F4A);

    return Scaffold(
      appBar: AppBar(title: const Text('Tutup Shift')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: MorphButton(
            state: _morph,
            label: 'Konfirmasi Tutup Shift',
            ikon: Icons.lock_outline,
            onPressed: _tutup,
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Kartu hero: kas seharusnya menurut sistem (angka bergulir)
              Reveal(
                index: 0,
                child: Container(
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
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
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
                      RollingText(
                        rupiah(kas),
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
                          _info('Modal Awal', rupiah(v('awal', s.openingCash))),
                          _info(
                            'Penjualan Tunai',
                            rupiah(v('tunai', s.cashSales)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      // QRIS masuk rekening, jadi tidak dihitung di kas laci
                      Row(
                        children: [
                          _info(
                            'QRIS (tidak masuk laci)',
                            rupiah(v('qris', s.qrisSales)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Kartu input kas aktual, nominal cepat, selisih, catatan
              Reveal(
                index: 1,
                child: Card(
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
                          // hitung ulang selisih setiap ketikan
                          onChanged: (_) => setState(() => _error = null),
                          style: AppText.title.copyWith(fontSize: 18),
                          decoration: const InputDecoration(prefixText: 'Rp '),
                        ),
                        const SizedBox(height: 12),
                        _label('Nominal Cepat'),
                        Row(
                          children: [
                            _chip(200000),
                            const SizedBox(width: 8),
                            _chip(300000),
                            const SizedBox(width: 8),
                            _chip(500000),
                            const SizedBox(width: 8),
                            _chip(1000000),
                          ],
                        ),
                        const SizedBox(height: 14),
                        // Selisih: merah muda = kurang, hijau muda = pas/lebih
                        AnimatedContainer(
                          duration: AppMotion.layout,
                          curve: Curves.easeOutCubic,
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
                                  color: warnaSel,
                                ),
                              ),
                              isi
                                  ? RollingText(
                                      '${kurang ? '- ' : ''}${rupiah(selisih.abs())}',
                                      style: AppText.title.copyWith(
                                        fontSize: 16,
                                        color: warnaSel,
                                      ),
                                    )
                                  : Text(
                                      '-',
                                      style: AppText.title.copyWith(
                                        fontSize: 16,
                                        color: warnaSel,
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}
