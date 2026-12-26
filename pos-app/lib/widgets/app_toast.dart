import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/motion.dart';

/// Toast pil di bagian atas layar: meluncur turun, hilang sendiri setelah 3 detik.
/// Dipasang di overlay utama, jadi tetap tampil walau layar sebelumnya sudah ditutup.
void tampilToast(
  BuildContext context, {
  required String judul,
  String? sub,
  String? aksi, // teks chip di kanan (opsional), misal 'Ulangi'
  VoidCallback? onAksi,
  IconData ikon = Icons.check_rounded,
  Color warna = const Color(0xFF1F6F4A),
}) {
  final overlay = Overlay.of(context, rootOverlay: true);
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _Toast(
      judul: judul,
      sub: sub,
      aksi: aksi,
      onAksi: onAksi,
      ikon: ikon,
      warna: warna,
      onSelesai: () => entry.remove(),
    ),
  );
  overlay.insert(entry);
}

class _Toast extends StatefulWidget {
  final String judul;
  final String? sub, aksi;
  final VoidCallback? onAksi;
  final IconData ikon;
  final Color warna;
  final VoidCallback onSelesai;

  const _Toast({
    required this.judul,
    required this.sub,
    required this.aksi,
    required this.onAksi,
    required this.ikon,
    required this.warna,
    required this.onSelesai,
  });

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: AppMotion.masuk, // masuk 250ms
    reverseDuration: AppMotion.keluar, // keluar 150ms
  );

  @override
  void initState() {
    super.initState();
    _c.forward(); // meluncur masuk
    // Setelah 3 detik: meluncur keluar, lalu hapus dari overlay
    Future.delayed(const Duration(seconds: 3), () async {
      if (!mounted) return;
      await _c.reverse();
      widget.onSelesai();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 12,
      left: 16,
      right: 16,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, -1.6),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: _c, curve: Curves.easeOutBack)),
            child: FadeTransition(
              opacity: _c,
              child: Material(
                color: Colors.white,
                elevation: 8,
                shadowColor: Colors.black26,
                borderRadius: BorderRadius.circular(28),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: widget.warna,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(widget.ikon, color: Colors.white, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.judul,
                              style: AppText.title.copyWith(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (widget.sub != null)
                              Text(
                                widget.sub!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSoft,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (widget.aksi != null)
                        GestureDetector(
                          onTap: widget.onAksi,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.peach,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              widget.aksi!,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.navy,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
