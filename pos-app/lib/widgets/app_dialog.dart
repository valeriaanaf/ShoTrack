import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Dialog bergaya ShoTrack dengan animasi (membesar + fade, ikon memantul).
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
  return showGeneralDialog<bool>(
    context: context,
    barrierDismissible: bisaDitutup,
    barrierLabel: 'Tutup',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (ctx, _, __) => Center(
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
                // Ikon bulat yang memantul saat muncul
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.elasticOut,
                  builder: (_, v, child) =>
                      Transform.scale(scale: v, child: child),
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
    // Animasi kotak dialog: fade + membesar dengan sedikit pantulan
    transitionBuilder: (ctx, anim, _, child) {
      final kurva = CurvedAnimation(
        parent: anim,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeIn,
      );
      return FadeTransition(
        opacity: anim,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.8, end: 1).animate(kurva),
          child: child,
        ),
      );
    },
  );
}
