import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Bottom bar gaya iPhone.
/// Kasir: Beranda | tombol + | Riwayat. Admin: Beranda | Laporan | Kelola Data.
class AppBottomBar extends StatelessWidget {
  final bool admin;
  final int index; // tab yang aktif
  final ValueChanged<int> onTap;
  final VoidCallback? onPlus; // aksi tombol + (khusus kasir)

  const AppBottomBar({
    super.key,
    required this.admin,
    required this.index,
    required this.onTap,
    this.onPlus,
  });

  /// Satu tab: ikon + titik penanda saat aktif.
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
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: aktif ? AppColors.navy : Colors.transparent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Tombol + amber di tengah (Pesanan Baru / Buka Shift).
  Widget _plus() => Expanded(
    child: Center(
      child: Material(
        color: AppColors.amber,
        elevation: 3,
        shape: const CircleBorder(
          side: BorderSide(color: AppColors.peach, width: 4),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPlus,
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
        // Tinggi bar dibatasi agar tidak melebar memenuhi layar
        child: SizedBox(
          height: 64,
          child: Row(
            children: admin
                ? [
                    _tab(Icons.grid_view_rounded, 0),
                    _tab(Icons.bar_chart_rounded, 1),
                    _tab(Icons.tune_rounded, 2),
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
