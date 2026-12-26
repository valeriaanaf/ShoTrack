import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/motion.dart';

/// Bottom bar gaya iPhone.
/// Kasir: Beranda | tombol + | Riwayat. Admin: Beranda | Laporan | Kelola Data.
class AppBottomBar extends StatelessWidget {
  final bool admin;
  final int index; // tab yang aktif
  final ValueChanged<int> onTap;
  final WidgetBuilder? plusBuka; // layar tujuan tombol + (khusus kasir)
  final VoidCallback? onPlusClosed; // dipanggil saat kembali dari layar tujuan
  final bool Function()?
  plusTahan; // true = tombol + ditahan (tidak membuka layar)

  const AppBottomBar({
    super.key,
    required this.admin,
    required this.index,
    required this.onTap,
    this.plusBuka,
    this.onPlusClosed,
    this.plusTahan,
  });

  /// Satu tab: ikon + titik penanda saat aktif (titik bergeser halus).
  Widget _tab(IconData icon, int i) {
    final aktif = index == i;
    return Expanded(
      child: InkWell(
        onTap: () => onTap(i),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 24,
                color: aktif ? AppColors.navy : AppColors.textSoft,
              ),
              const SizedBox(height: 4),
              AnimatedContainer(
                duration: AppMotion.masuk,
                curve: AppMotion.kurvaMasuk,
                width: aktif ? 6 : 0,
                height: 6,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.navy,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Tombol + amber di tengah: saat diketuk, tumbuh menjadi layar tujuan.
  Widget _plus() => Expanded(
    child: Center(
      child: SharedOpen(
        warna: AppColors.amber,
        elevasi: 3,
        bentuk: const CircleBorder(
          side: BorderSide(color: AppColors.peach, width: 4),
        ),
        onClosed: onPlusClosed,
        buka: plusBuka ?? (_) => const SizedBox.shrink(),
        tutup: (c, open) => InkWell(
          onTap: () {
            if (plusTahan?.call() == true) return;
            open();
          },
          child: const SizedBox(
            width: 52,
            height: 52,
            child: Icon(Icons.add, color: AppColors.onAmber),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: admin
                ? [
                    _tab(Icons.grid_view_rounded, 0), // Beranda
                    _tab(Icons.receipt_long_outlined, 1), // Riwayat
                    _tab(Icons.bar_chart_rounded, 2), // Laporan
                    _tab(Icons.tune_rounded, 3), // Kelola Data
                  ]
                : [
                    _tab(Icons.grid_view_rounded, 0),
                    _plus(),
                    _tab(Icons.receipt_long_outlined, 1),
                  ],
          ),
        ),
      ),
    );
  }
}
