import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import '../theme/motion.dart';
import '../widgets/error_retry.dart';
import '../widgets/period_hero.dart';
import '../widgets/transaction_card.dart';

/// Layar Riwayat Penjualan (admin dan kasir).
/// Kasir hanya melihat transaksinya sendiri, admin melihat semua (diatur server).
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  DateTime _tanggal = DateTime.now();
  List<Map<String, dynamic>> _data = [];
  String _metode = 'semua'; // filter daftar: semua | tunai | qris
  bool _loading = true;
  String? _error;
  int _req = 0; // penanda permintaan terbaru (hasil permintaan lama diabaikan)

  @override
  void initState() {
    super.initState();
    _muat();
  }

  /// GET /transactions?date=yyyy-MM-dd. senyap = tanpa spinner (tarik refresh).
  Future<void> _muat({bool senyap = false}) async {
    final id = ++_req;
    if (!senyap) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    String? error;
    List<Map<String, dynamic>>? hasil;
    try {
      final res = await ApiClient.instance.dio.get(
        '/transactions',
        queryParameters: {'date': DateFormat('yyyy-MM-dd').format(_tanggal)},
      );
      if (res.statusCode == 200) {
        hasil = List<Map<String, dynamic>>.from(res.data);
      } else {
        error = res.data['message']?.toString() ?? 'Gagal memuat riwayat.';
      }
    } catch (_) {
      error = 'Tidak bisa terhubung ke server.';
    }
    if (!mounted || id != _req) return; // ada permintaan yang lebih baru
    setState(() {
      _loading = false;
      _error = error;
      if (hasil != null) _data = hasil;
    });
  }

  /// Total transaksi; metode null = semua metode.
  double _jumlah(String? metode) => _data
      .where((t) => metode == null || t['payment_method'] == metode)
      .fold<double>(0, (s, t) => s + (double.tryParse('${t['total']}') ?? 0));

  /// Tanggal terpilih adalah hari ini (tidak boleh maju lagi).
  bool get _hariIni {
    final n = DateTime.now();
    return _tanggal.year == n.year &&
        _tanggal.month == n.month &&
        _tanggal.day == n.day;
  }

  /// Geser tanggal sehari ke belakang (-1) atau depan (+1).
  void _geser(int hari) {
    if (hari > 0 && _hariIni) return;
    setState(() => _tanggal = _tanggal.add(Duration(days: hari)));
    _muat();
  }

  /// Kalender untuk memilih tanggal.
  Future<void> _pilihTanggal() async {
    final dipilih = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2026),
      lastDate: DateTime.now(),
    );
    if (dipilih == null) return;
    setState(() => _tanggal = dipilih);
    _muat();
  }

  /// Chip filter metode: navy kalau dipilih, putih kalau tidak.
  Widget _chip(String label, String nilai) {
    final aktif = _metode == nilai;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: SpringTap(
        child: GestureDetector(
          onTap: () => setState(() => _metode = nilai),
          child: AnimatedContainer(
            duration: AppMotion.status,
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

  /// Tampilan kosong (belum ada transaksi / tidak cocok dengan filter).
  Widget _kosong() => Padding(
    padding: const EdgeInsets.symmetric(vertical: 48),
    child: Column(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: const BoxDecoration(
            color: AppColors.peach,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.receipt_long_outlined, color: AppColors.navy),
        ),
        const SizedBox(height: 12),
        Text(
          _data.isEmpty
              ? 'Belum ada transaksi pada tanggal ini.'
              : 'Tidak ada transaksi dengan metode ini.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSoft),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AuthProvider>().isAdmin;
    // Daftar mengikuti filter metode; hero tetap menghitung semua transaksi
    final daftar = _data
        .where((t) => _metode == 'semua' || t['payment_method'] == _metode)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Penjualan')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: RefreshIndicator(
            onRefresh: () => _muat(senyap: true), // tarik untuk menyegarkan
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                Reveal(
                  index: 0,
                  child: PeriodHero(
                    judul: 'Total Omzet',
                    label: tanggalPanjang(_tanggal),
                    onKiri: () => _geser(-1),
                    onKanan: _hariIni ? null : () => _geser(1),
                    onLabel: _pilihTanggal,
                    jumlah: _data.length,
                    total: _jumlah(null),
                    tunai: _jumlah('tunai'),
                    qris: _jumlah('qris'),
                  ),
                ),
                const SizedBox(height: 12),
                Reveal(
                  index: 1,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _chip('Semua', 'semua'),
                        _chip('Tunai', 'tunai'),
                        _chip('QRIS', 'qris'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_error != null)
                  ErrorRetry(pesan: _error!, onRetry: () => _muat())
                else if (daftar.isEmpty)
                  _kosong()
                else
                  // Kartu muncul bertahap; key = id agar tidak animasi ulang
                  for (final (i, t) in daftar.indexed)
                    Reveal(
                      key: ValueKey(t['id']),
                      index: 2 + i,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: TransactionCard(t: t, tampilKasir: admin),
                      ),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
