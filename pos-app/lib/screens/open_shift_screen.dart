import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../providers/auth_provider.dart';
import '../providers/shift_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/app_toast.dart';
import '../theme/motion.dart';

/// Label shift dari jam (hanya tampilan, tidak disimpan di backend).
String labelShift(DateTime t) {
  if (t.hour < 12) return 'Shift Pagi';
  if (t.hour < 18) return 'Shift Sore';
  return 'Shift Malam';
}

/// Layar Buka Shift (desain Stitch).
class OpenShiftScreen extends StatefulWidget {
  const OpenShiftScreen({super.key});

  @override
  State<OpenShiftScreen> createState() => _OpenShiftScreenState();
}

class _OpenShiftScreenState extends State<OpenShiftScreen> {
  final _kasAwal = TextEditingController();
  MorphState _morph = MorphState.diam; // tombol: diam, proses, sukses
  String? _error;

  /// Dijalankan saat tombol Buka Shift ditekan.
  /// Dijalankan saat tombol ditekan: spinner, centang, toast, kembali ke beranda.
  Future<void> _buka() async {
    if (_morph != MorphState.diam) return; // abaikan tekan ganda
    if (_kasAwal.text.isEmpty) {
      setState(() => _error = 'Kas awal wajib diisi.');
      return;
    }
    final kas = angka(_kasAwal.text);
    setState(() {
      _morph = MorphState.proses; // tombol menyusut jadi spinner
      _error = null;
    });
    try {
      final pesan = await context.read<ShiftProvider>().open(kas);
      if (!mounted) return;
      if (pesan != null) {
        setState(() {
          _morph = MorphState.diam;
          _error = pesan;
        });
        return;
      }
      setState(() => _morph = MorphState.sukses); // centang hijau
      await Future.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;
      // Toast dipasang sebelum layar ditutup agar tetap tampil di beranda
      tampilToast(
        context,
        judul: 'Shift berhasil dibuka',
        sub:
            'Kas awal ${rupiah(kas)} · ${DateFormat('HH:mm').format(DateTime.now())} WIB',
      );
      Navigator.pop(context); // kembali ke beranda
    } catch (e) {
      // Apa pun yang gagal, tombol tidak boleh macet
      if (!mounted) return;
      setState(() {
        _morph = MorphState.diam;
        _error = 'Terjadi kesalahan: $e';
      });
    }
  }

  @override
  void dispose() {
    _kasAwal.dispose();
    super.dispose();
  }

  /// Tombol nominal cepat; navy kalau nilainya sama dengan isian.
  Widget _chip(int n) {
    final aktif = angka(_kasAwal.text) == n;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _kasAwal.text = '$n'),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: aktif ? AppColors.navy : AppColors.peach,
            borderRadius: BorderRadius.circular(99),
          ),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final nama = context.watch<AuthProvider>().user?['name'] ?? '';
    final sekarang = DateTime.now();
    return Scaffold(
      appBar: AppBar(title: const Text('Buka Shift')),
      // Tombol utama menempel di bawah
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: MorphButton(
            state: _morph,
            label: 'Buka Shift & Mulai Kasir',
            ikon: Icons.play_arrow_rounded,
            onPressed: _buka,
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Kartu hero: kasir bertugas (muncul pertama)
              Reveal(
                index: 0,
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.navy,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Kasir Bertugas',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.amber,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              labelShift(sekarang),
                              style: const TextStyle(
                                color: AppColors.onAmber,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  nama,
                                  style: AppText.title.copyWith(
                                    color: Colors.white,
                                    fontSize: 24,
                                  ),
                                ),
                                Text(
                                  '${DateFormat('dd/MM/yyyy · HH:mm').format(sekarang)} WIB',
                                  style: const TextStyle(color: Colors.white70),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: 48,
                            height: 48,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.point_of_sale,
                              color: AppColors.navy,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Kartu input modal awal (muncul 40ms setelah hero)
              Reveal(
                index: 1,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Modal Awal Kas (Rp)',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSoft,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _kasAwal,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          onChanged: (_) =>
                              setState(() {}), // sorot nominal cepat
                          style: AppText.title.copyWith(fontSize: 20),
                          decoration: const InputDecoration(prefixText: 'Rp '),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Nominal Cepat',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSoft,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            _chip(200000),
                            const SizedBox(width: 8),
                            _chip(300000),
                            const SizedBox(width: 8),
                            _chip(500000),
                          ],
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
