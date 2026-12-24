import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import '../screens/receipt_screen.dart';
import '../theme/app_theme.dart';
import '../theme/motion.dart';
import 'app_toast.dart';

/// Mengambil detail transaksi lalu membukanya sebagai struk virtual.
/// Dipakai Riwayat dan Laporan (admin boleh membuka struk siapa pun).
Future<void> bukaStruk(BuildContext context, int id) async {
  try {
    final res = await ApiClient.instance.dio.get('/transactions/$id');
    if (!context.mounted) return;
    if (res.statusCode == 200) {
      Navigator.push(
        context,
        AppRoute(ReceiptScreen(data: Map<String, dynamic>.from(res.data))),
      );
    } else {
      _gagal(
        context,
        res.data['message']?.toString() ?? 'Gagal membuka struk.',
      );
    }
  } catch (_) {
    if (!context.mounted) return;
    _gagal(context, 'Tidak bisa terhubung ke server.');
  }
}

/// Toast merah saat struk gagal dibuka.
void _gagal(BuildContext c, String pesan) => tampilToast(
  c,
  judul: 'Gagal membuka struk',
  sub: pesan,
  ikon: Icons.priority_high_rounded,
  warna: AppColors.error,
);

/// Kartu satu transaksi: nomor struk, jam, jenis pesanan, metode, total.
/// Ketuk kartu = buka struk.
class TransactionCard extends StatelessWidget {
  final Map<String, dynamic> t; // satu transaksi dari API
  final bool tampilKasir; // tampilkan nama kasir di baris keterangan
  const TransactionCard({super.key, required this.t, this.tampilKasir = false});

  @override
  Widget build(BuildContext context) {
    // Server mengirim waktu UTC; toLocal() mengubahnya ke jam perangkat
    final jam = DateFormat('HH:mm')
        .format(DateTime.parse(t['created_at']).toLocal());
    final jenis = t['order_type'] == 'dine_in'
        ? 'Dine In${t['table_no'] != null ? ' / Meja ${t['table_no']}' : ''}'
        : 'Takeaway';
    final qris = t['payment_method'] == 'qris';
    final kasir = tampilKasir ? ' · ${t['user']?['name'] ?? '-'}' : '';

    return SpringTap(
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => bukaStruk(context, t['id']),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${t['invoice_no']}',
                        style: AppText.mono.copyWith(color: AppColors.text),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$jam · $jenis$kasir',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSoft,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Lencana metode: amber = QRIS, peach = tunai
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: qris ? AppColors.amber : AppColors.peach,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          qris ? 'QRIS' : 'Tunai',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: qris ? AppColors.onAmber : AppColors.navy,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  rupiah(double.tryParse('${t['total']}') ?? 0),
                  style: AppText.title.copyWith(fontSize: 16),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: AppColors.textSoft,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
