import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import '../theme/app_theme.dart';
import '../theme/motion.dart';

/// Kartu hero navy: navigasi periode (panah + label), total, jumlah transaksi,
/// dan rincian Tunai vs QRIS. Semua angka bergulir saat berubah.
class PeriodHero extends StatelessWidget {
  final String judul; // contoh: "Total Omzet"
  final String label; // teks periode (tanggal / bulan)
  final VoidCallback onKiri; // periode sebelumnya
  final VoidCallback? onKanan; // periode berikutnya (null = nonaktif)
  final VoidCallback onLabel; // ketuk label: buka kalender
  final int jumlah; // jumlah transaksi
  final double total, tunai, qris;

  const PeriodHero({
    super.key,
    required this.judul,
    required this.label,
    required this.onKiri,
    required this.onKanan,
    required this.onLabel,
    required this.jumlah,
    required this.total,
    required this.tunai,
    required this.qris,
  });

  /// Tombol panah; memudar saat nonaktif.
  Widget _panah(IconData i, VoidCallback? onTap) => IconButton(
    onPressed: onTap,
    visualDensity: VisualDensity.compact,
    icon: Icon(i, color: onTap == null ? Colors.white24 : Colors.white),
  );

  /// Satu kolom rincian (label kecil + angka bergulir).
  Widget _info(String l, double n) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l, style: const TextStyle(color: Colors.white70, fontSize: 11)),
        RollingText(
          rupiah(n),
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: AppColors.navy,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(
      children: [
        // Navigasi periode
        Row(
          children: [
            _panah(Icons.chevron_left, onKiri),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onLabel,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.calendar_today,
                      size: 14,
                      color: Colors.white70,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      label,
                      style: AppText.title.copyWith(
                        color: Colors.white,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _panah(Icons.chevron_right, onKanan),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              judul,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFF3D6473),
                borderRadius: BorderRadius.circular(99),
              ),
              child: RollingText(
                '$jumlah Transaksi',
                style: const TextStyle(color: Colors.white, fontSize: 11),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: RollingText(
            rupiah(total),
            style: AppText.title.copyWith(color: Colors.white, fontSize: 28),
          ),
        ),
        const SizedBox(height: 12),
        const Divider(color: Color(0xFF3D6473), height: 1),
        const SizedBox(height: 12),
        Row(children: [_info('Tunai', tunai), _info('QRIS', qris)]),
      ],
    ),
  );
}
