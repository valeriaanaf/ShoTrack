import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import '../theme/app_theme.dart';
import '../theme/motion.dart';

/// Struk Virtual (desain Stitch).
/// Menerima balasan API {transaction: {...}, store: {...}}, dipakai setelah
/// pembayaran dan untuk "Lihat Struk" di Riwayat.
class ReceiptScreen extends StatefulWidget {
  final Map<String, dynamic> data;
  const ReceiptScreen({super.key, required this.data});

  @override
  State<ReceiptScreen> createState() => _ReceiptScreenState();
}

class _ReceiptScreenState extends State<ReceiptScreen> {
  MorphState _morph = MorphState.diam; // tombol Selesai

  /// Server mengirim angka sebagai teks, jadi diubah dulu ke double.
  double _n(dynamic v) => double.tryParse('$v') ?? 0;

  /// Tombol Selesai: spinner, lalu centang hijau, lalu kembali.
  Future<void> _selesai() async {
    if (_morph != MorphState.diam) return; // abaikan tekan ganda
    setState(() => _morph = MorphState.proses);
    await Future.delayed(const Duration(milliseconds: 550));
    if (!mounted) return;
    setState(() => _morph = MorphState.sukses);
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    Navigator.pop(context); // kembali ke layar sebelumnya
  }

  /// Satu baris font mono: label di kiri, nilai di kanan.
  Widget _baris(String l, String v, {Color? warna}) {
    final gaya = AppText.mono.copyWith(color: warna ?? AppColors.textSoft);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: Text(l, style: gaya)),
          const SizedBox(width: 12),
          Text(v, style: gaya),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Map<String, dynamic>.from(widget.data['transaction']);
    final s = Map<String, dynamic>.from(widget.data['store'] ?? {});
    final detail = List<Map<String, dynamic>>.from(t['details']);
    // Server mengirim waktu UTC; toLocal() mengubahnya ke jam perangkat (WIB)
    final tanggal = DateFormat('dd/MM/yyyy HH:mm')
        .format(DateTime.parse(t['created_at']).toLocal());
    final dineIn = t['order_type'] == 'dine_in';
    final qris = t['payment_method'] == 'qris'; // QRIS = bayar pas
    final diskon = _n(t['discount_amount']);
    // Alamat dan telepon digabung, bagian yang kosong dilewati
    final alamat = [
      s['address'],
      s['phone'],
    ].where((e) => e != null && '$e'.isNotEmpty).join(' · ');

    return Scaffold(
      appBar: AppBar(title: const Text('Struk Virtual')),
      // Tombol Selesai menempel di bawah, muncul paling akhir
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Reveal(
            index: 6,
            child: MorphButton(
              state: _morph,
              label: 'Selesai',
              onPressed: _selesai,
            ),
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Hero navy: pembayaran lunas + metode, total bergulir, centang amber
              Reveal(
                index: 0,
                child: Container(
                  padding: const EdgeInsets.all(20),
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
                            Text(
                              'Pembayaran Lunas · ${qris ? 'QRIS' : 'Tunai'}',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 4),
                            RollingText(
                              rupiah(_n(t['total'])),
                              style: AppText.title.copyWith(
                                color: Colors.white,
                                fontSize: 24,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Lingkaran amber + centang yang memantul dengan pegas
                      SpringIn(
                        delay: const Duration(milliseconds: 80),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(
                            color: AppColors.amber,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            color: AppColors.onAmber,
                            size: 24,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Kartu struk putih
              Reveal(
                index: 1,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Kepala: identitas outlet (dari tabel settings)
                        Text(
                          '${s['store_name'] ?? ''}',
                          textAlign: TextAlign.center,
                          style: AppText.title.copyWith(fontSize: 18),
                        ),
                        if (alamat.isNotEmpty)
                          Text(
                            alamat,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSoft,
                            ),
                          ),
                        const _GarisPutus(),
                        _baris(
                          'No',
                          '${t['invoice_no']}',
                          warna: AppColors.text,
                        ),
                        _baris('Tanggal', tanggal),
                        _baris('Kasir', '${t['user']?['name'] ?? '-'}'),
                        _baris(
                          'Pesanan',
                          dineIn
                              ? 'Dine In${t['table_no'] != null ? ' / Meja ${t['table_no']}' : ''}'
                              : 'Takeaway',
                        ),
                        if (t['customer_name'] != null)
                          _baris('Pemesan', '${t['customer_name']}'),
                        const _GarisPutus(),
                        // Rincian menu: tiap baris muncul bertahap (stagger)
                        for (var i = 0; i < detail.length; i++)
                          Reveal(
                            index: 2 + i,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _baris(
                                  '${detail[i]['product']['name']} (${detail[i]['quantity']}x)',
                                  rupiah(_n(detail[i]['subtotal'])),
                                  warna: AppColors.text,
                                ),
                                // Catatan item (kalau ada)
                                if (detail[i]['note'] != null)
                                  Text(
                                    '  catatan: ${detail[i]['note']}',
                                    style: AppText.mono.copyWith(
                                      fontSize: 11,
                                      color: AppColors.textSoft,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        const _GarisPutus(),
                        _baris('Subtotal', rupiah(_n(t['subtotal']))),
                        if (diskon > 0)
                          _baris(
                            t['discount'] != null
                                ? 'Diskon ${t['discount']['name']}'
                                : 'Diskon (kadaluarsa)',
                            '- ${rupiah(diskon)}',
                          ),
                        _baris('Pajak', rupiah(_n(t['tax_amount']))),
                        // TOTAL: label tebal, angka bergulir
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'TOTAL',
                                style: AppText.title.copyWith(fontSize: 16),
                              ),
                              RollingText(
                                rupiah(_n(t['total'])),
                                style: AppText.title.copyWith(fontSize: 16),
                              ),
                            ],
                          ),
                        ),
                        // Tunai: tampil Tunai + Kembalian. QRIS: hanya metode.
                        if (qris)
                          _baris('Metode', 'QRIS')
                        else ...[
                          _baris('Tunai', rupiah(_n(t['paid_amount']))),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Kembalian',
                                  style: AppText.mono.copyWith(
                                    color: AppColors.textSoft,
                                  ),
                                ),
                                RollingText(
                                  rupiah(_n(t['change_amount'])),
                                  style: AppText.mono.copyWith(
                                    color: AppColors.textSoft,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        // Kotak peach: info Wi-Fi + kalimat penutup
                        Reveal(
                          index: 2 + detail.length,
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.peach,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              children: [
                                if (s['wifi_name'] != null)
                                  Text(
                                    'WiFi: ${s['wifi_name']} · Pass: ${s['wifi_password'] ?? '-'}',
                                    textAlign: TextAlign.center,
                                    style: AppText.mono.copyWith(
                                      fontSize: 11,
                                      color: AppColors.navy,
                                    ),
                                  ),
                                Text(
                                  '${s['receipt_footer'] ?? 'Terima kasih'}',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.navy,
                                  ),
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
            ],
          ),
        ),
      ),
    );
  }
}

/// Garis putus-putus pemisah bagian struk (menyesuaikan lebar).
class _GarisPutus extends StatelessWidget {
  const _GarisPutus();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: LayoutBuilder(
      builder: (_, box) {
        final jumlah = (box.maxWidth / 8).floor(); // 4px garis + 4px jarak
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            jumlah,
            (_) => Container(width: 4, height: 1, color: AppColors.line),
          ),
        );
      },
    ),
  );
}
