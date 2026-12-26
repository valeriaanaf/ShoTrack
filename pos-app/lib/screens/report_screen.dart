import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../theme/app_theme.dart';
import '../theme/motion.dart';
import '../widgets/error_retry.dart';
import '../widgets/period_hero.dart';
import '../widgets/transaction_card.dart';

/// Layar Laporan Penjualan, khusus admin.
class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  String _periode = 'daily'; // daily | monthly
  DateTime _tanggal = DateTime.now();
  Map<String, dynamic>? _data;
  bool _loading = true;
  String? _error;
  int _req = 0; // penanda permintaan terbaru

  @override
  void initState() {
    super.initState();
    _muat();
  }

  /// GET /reports/sales?period=...&date=...
  Future<void> _muat() async {
    final id = ++_req;
    setState(() {
      _loading = true;
      _error = null;
    });
    String? error;
    Map<String, dynamic>? hasil;
    try {
      final res = await ApiClient.instance.dio.get(
        '/reports/sales',
        queryParameters: {
          'period': _periode,
          'date': DateFormat('yyyy-MM-dd').format(_tanggal),
        },
      );
      if (res.statusCode == 200) {
        hasil = Map<String, dynamic>.from(res.data);
      } else {
        error = res.data['message']?.toString() ?? 'Gagal memuat laporan.';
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

  /// Ambil angka dari respons (kosong = 0).
  double _v(String k) => (_data?[k] as num?)?.toDouble() ?? 0;

  /// Boleh maju ke periode berikutnya? (tidak boleh melewati hari/bulan ini)
  bool get _bisaMaju {
    final n = DateTime.now();
    return _periode == 'daily'
        ? DateTime(
            _tanggal.year,
            _tanggal.month,
            _tanggal.day,
          ).isBefore(DateTime(n.year, n.month, n.day))
        : DateTime(
            _tanggal.year,
            _tanggal.month,
          ).isBefore(DateTime(n.year, n.month));
  }

  /// Geser periode: harian = 1 hari, bulanan = 1 bulan.
  void _geser(int arah) {
    if (arah > 0 && !_bisaMaju) return;
    setState(() {
      _tanggal = _periode == 'daily'
          ? _tanggal.add(Duration(days: arah))
          : DateTime(_tanggal.year, _tanggal.month + arah, 1);
    });
    _muat();
  }

  /// Ganti Harian/Bulanan.
  void _ganti(String p) {
    if (p == _periode) return;
    setState(() => _periode = p);
    _muat();
  }

  /// Kalender (bulanan memakai bulan dari tanggal yang dipilih).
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

  /// Pil dua pilihan Harian / Bulanan: penanda putih meluncur.
  Widget _pil() {
    Widget label(String t, String nilai) => Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _ganti(nilai),
        child: Container(
          height: 40,
          alignment: Alignment.center,
          child: AnimatedDefaultTextStyle(
            duration: AppMotion.status,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _periode == nilai ? AppColors.text : AppColors.textSoft,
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
            alignment: _periode == 'daily'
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
          Row(
            children: [label('Harian', 'daily'), label('Bulanan', 'monthly')],
          ),
        ],
      ),
    );
  }

  /// Kotak ringkasan kecil (Diskon / Pajak).
  Widget _kartu(String judul, double nilai, Color bg, Color fg) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(judul, style: TextStyle(color: fg, fontSize: 12)),
        const SizedBox(height: 6),
        RollingText(
          rupiah(nilai),
          style: AppText.title.copyWith(color: fg, fontSize: 18),
        ),
      ],
    ),
  );

  /// Isi laporan: ringkasan angka dan rincian transaksi.
  List<Widget> _isi() {
    final trx = List<Map<String, dynamic>>.from(_data?['transactions'] ?? []);
    return [
      Reveal(
        index: 2,
        child: Row(
          children: [
            Expanded(
              child: _kartu(
                'Total Diskon',
                _v('total_discount'),
                AppColors.peach,
                AppColors.navy,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _kartu(
                'Total Pajak',
                _v('total_tax'),
                Colors.white,
                AppColors.text,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      // Pendapatan bersih = total penjualan - pajak
      Reveal(
        index: 3,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Pendapatan Bersih',
                      style: TextStyle(fontSize: 12, color: AppColors.textSoft),
                    ),
                    const SizedBox(height: 6),
                    RollingText(
                      rupiah(_v('total_income')),
                      style: AppText.title.copyWith(fontSize: 20),
                    ),
                    const Text(
                      'Total penjualan dikurangi pajak',
                      style: TextStyle(fontSize: 11, color: AppColors.textSoft),
                    ),
                  ],
                ),
              ),
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: AppColors.peach,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: AppColors.navy,
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 20),
      Reveal(
        index: 4,
        child: Text(
          'Rincian Transaksi',
          style: AppText.title.copyWith(fontSize: 18),
        ),
      ),
      const SizedBox(height: 10),
      if (trx.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Center(
            child: Text(
              'Belum ada transaksi pada periode ini.',
              style: TextStyle(color: AppColors.textSoft),
            ),
          ),
        ),
      for (final (i, t) in trx.indexed)
        Reveal(
          key: ValueKey(t['id']),
          index: 5 + i,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: TransactionCard(t: t, tampilKasir: true),
          ),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Laporan Penjualan')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: RefreshIndicator(
            onRefresh: _muat, // tarik untuk menyegarkan
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                Reveal(index: 0, child: _pil()),
                const SizedBox(height: 12),
                if (_loading && _data != null)
                  ErrorRetry(pesan: _error!, onRetry: _muat)
                else if (_data == null)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: LinearProgressIndicator(
                      minHeight: 2,
                      color: AppColors.navy,
                      backgroundColor: AppColors.line,
                    ),
                  )
                else ...[
                  Reveal(
                    index: 1,
                    child: PeriodHero(
                      judul: 'Total Penjualan',
                      label: _periode == 'daily'
                          ? tanggalPanjang(_tanggal)
                          : bulanTahun(_tanggal),
                      onKiri: () => _geser(-1),
                      onKanan: _bisaMaju ? () => _geser(1) : null,
                      onLabel: _pilihTanggal,
                      jumlah: _v('transaction_count').toInt(),
                      total: _v('total_sales'),
                      tunai: _v('cash_total'),
                      qris: _v('qris_total'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ..._isi(),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
