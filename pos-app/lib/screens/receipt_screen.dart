import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../core/format.dart';

/// Struk Virtual (rancangan: Gambar 3.13).
/// Menerima balasan API berbentuk {transaction: {...}, store: {...}},
/// jadi bisa dipakai setelah pembayaran dan juga untuk "Lihat Struk" di Riwayat.
class ReceiptScreen extends StatelessWidget {
  final Map<String, dynamic> data;
  const ReceiptScreen({super.key, required this.data});

  double _n(dynamic v) =>
      double.tryParse('$v') ?? 0; // server mengirim angka sebagai teks

  @override
  Widget build(BuildContext context) {
    final t = Map<String, dynamic>.from(data['transaction']);
    final s = Map<String, dynamic>.from(data['store'] ?? {});
    final detail = List<Map<String, dynamic>>.from(t['details']);
    // Server mengirim waktu UTC; toLocal() mengubahnya ke jam perangkat (WIB)
    final tanggal = DateFormat('dd/MM/yyyy HH:mm')
        .format(DateTime.parse(t['created_at']).toLocal());
    final dineIn = t['order_type'] == 'dine_in';
    final diskon = _n(t['discount_amount']);

    return Scaffold(
      appBar: AppBar(title: const Text('Struk Virtual')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: Colors.black26),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Kepala struk: identitas outlet (dari tabel settings)
                    Text(
                      '${s['store_name'] ?? ''}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (s['address'] != null)
                      Text(
                        '${s['address']}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12),
                      ),
                    if (s['phone'] != null)
                      Text(
                        '${s['phone']}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12),
                      ),
                    const Divider(height: 24),
                    _kv('No', '${t['invoice_no']}'),
                    _kv('Tanggal', tanggal),
                    _kv('Kasir', '${t['user']?['name'] ?? '-'}'),
                    _kv(
                      'Pesanan',
                      dineIn
                          ? 'Dine In${t['table_no'] != null ? ' / Meja ${t['table_no']}' : ''}'
                          : 'Takeaway',
                    ),
                    if (t['customer_name'] != null)
                      _kv('Pemesan', '${t['customer_name']}'),
                    const Divider(height: 24),
                    // Rincian menu
                    for (final d in detail) ...[
                      _kv('${d['product']['name']}', rupiah(_n(d['subtotal']))),
                      Text(
                        '  ${d['quantity']} x ${rupiah(_n(d['price']))}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.black54,
                        ),
                      ),
                      if (d['note'] != null)
                        Text(
                          '  catatan: ${d['note']}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.black54,
                          ),
                        ),
                    ],
                    const Divider(height: 24),
                    _kv('Subtotal', rupiah(_n(t['subtotal']))),
                    if (diskon > 0)
                      _kv(
                        t['discount'] != null
                            ? 'Diskon ${t['discount']['name']}'
                            : 'Diskon (kadaluarsa)',
                        '- ${rupiah(diskon)}',
                      ),
                    _kv('Pajak', rupiah(_n(t['tax_amount']))),
                    _kv('TOTAL', rupiah(_n(t['total'])), tebal: true),
                    _kv('Tunai', rupiah(_n(t['paid_amount']))),
                    _kv('Kembali', rupiah(_n(t['change_amount']))),
                    const Divider(height: 24),
                    // Info Wi-Fi untuk pelanggan
                    if (s['wifi_name'] != null) ...[
                      _kv('WiFi', '${s['wifi_name']}'),
                      _kv('Pass', '${s['wifi_password'] ?? '-'}'),
                      const Divider(height: 24),
                    ],
                    Text(
                      '${s['receipt_footer'] ?? 'Terima kasih'}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.pop(
                  context,
                ), // kembali ke layar sebelumnya (menu utama)
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: const StadiumBorder(),
                ),
                child: const Text('Selesai'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Satu baris: label di kiri, nilai di kanan.
  Widget _kv(String l, String n, {bool tebal = false}) {
    final gaya = TextStyle(
      fontSize: 13,
      fontWeight: tebal ? FontWeight.w700 : FontWeight.w400,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: Text(l, style: gaya)),
          const SizedBox(width: 12),
          Text(n, style: gaya),
        ],
      ),
    );
  }
}
