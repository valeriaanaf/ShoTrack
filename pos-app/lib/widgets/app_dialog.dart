import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/motion.dart';

/// Dialog bergaya ShoTrack: membesar + fade saat muncul (250ms),
/// menghilang lebih cepat (150ms), ikon memantul dengan pegas.
/// Mengembalikan true kalau tombol utama ditekan, false kalau Batal.
Future<bool?> tampilDialog(
  BuildContext context, {
  required IconData ikon,
  Color ikonWarna = AppColors.navy,
  Color ikonLatar = AppColors.peach,
  required String judul,
  String? pesan,
  Widget? isi, // isi tambahan di bawah pesan (misal kotak selisih)
  String tombol = 'OK',
  String? tombolBatal, // kalau diisi, muncul tombol Batal
  bool bisaDitutup = true,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: bisaDitutup,
    barrierColor: Colors.black54,
    animationStyle: const AnimationStyle(
      duration: AppMotion.masuk,
      reverseDuration: AppMotion.keluar,
      curve: AppMotion.kurvaMasuk,
      reverseCurve: AppMotion.kurvaKeluar,
    ),
    builder: (ctx) {
      // Animasi rute dipakai untuk efek membesar (fade sudah dari dialog)
      final anim = ModalRoute.of(ctx)!.animation!;
      return Center(
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.85, end: 1).animate(
            CurvedAnimation(
              parent: anim,
              curve: AppMotion.kurvaMasuk,
              reverseCurve: AppMotion.kurvaKeluar,
            ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SpringIn(
                      delay: const Duration(milliseconds: 120),
                      child: Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          color: ikonLatar,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(ikon, size: 34, color: ikonWarna),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      judul,
                      textAlign: TextAlign.center,
                      style: AppText.title.copyWith(fontSize: 20),
                    ),
                    if (pesan != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        pesan,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.textSoft),
                      ),
                    ],
                    if (isi != null) ...[const SizedBox(height: 16), isi],
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        if (tombolBatal != null) ...[
                          Expanded(
                            child: FilledButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.peach,
                                foregroundColor: AppColors.navy,
                              ),
                              child: Text(tombolBatal),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: FilledButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: Text(tombol),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
