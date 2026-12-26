import 'package:animations/animations.dart';
import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';

/// Durasi dan kurva gerak, disamakan dengan referensi Stitch.
class AppMotion {
  static const status = Duration(milliseconds: 150); // warna chip/tombol
  static const masuk = Duration(milliseconds: 250); // dialog, toast, sheet
  static const keluar = Duration(milliseconds: 150);
  static const stagger = Duration(milliseconds: 360); // satu elemen muncul
  static const jedaStagger = Duration(milliseconds: 40); // jeda antar elemen
  static const shared = Duration(milliseconds: 250); // shared element
  static const angka = Duration(milliseconds: 280); // angka menghitung naik
  static const layout = Duration(milliseconds: 260); // item geser posisi

  /// cubic-bezier(0.22, 1.12, 0.36, 1): melampaui sedikit lalu mengendap.
  static const kurvaPegas = Cubic(0.22, 1.12, 0.36, 1.0);
  static const kurvaMasuk = Curves.easeOutCubic;
  static const kurvaKeluar = Curves.easeIn;

  /// Pegas fisika untuk efek tekan dan ikon.
  static const pegas = SpringDescription(mass: 1, stiffness: 380, damping: 22);
}

/// Rute halaman: naik dari bawah 24px + fade (masuk 250ms), keluar 150ms.
class AppRoute<T> extends PageRouteBuilder<T> {
  AppRoute(Widget halaman)
    : super(
        transitionDuration: AppMotion.shared,
        reverseTransitionDuration: AppMotion.keluar,
        pageBuilder: (_, _, _) => halaman,
        transitionsBuilder: (_, anim, _, child) {
          final naik = CurvedAnimation(
            parent: anim,
            curve: AppMotion.kurvaPegas,
            reverseCurve: Curves.easeIn,
          );
          final fade = CurvedAnimation(
            parent: anim,
            curve: Curves.easeOut,
            reverseCurve: Curves.easeIn,
          );
          return FadeTransition(
            opacity: fade,
            child: AnimatedBuilder(
              animation: naik,
              builder: (_, c) => Transform.translate(
                offset: Offset(0, 24 * (1 - naik.value)),
                child: c,
              ),
              child: child,
            ),
          );
        },
      );
}

/// Pergantian layar utama (misal Login ke Beranda): naik + fade.
class HalamanBerganti extends StatelessWidget {
  final Object kunci;
  final Widget child;
  const HalamanBerganti({super.key, required this.kunci, required this.child});

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: AppMotion.stagger,
    reverseDuration: AppMotion.keluar,
    transitionBuilder: (c, anim) {
      final naik = CurvedAnimation(parent: anim, curve: AppMotion.kurvaPegas);
      final fade = CurvedAnimation(parent: anim, curve: Curves.easeOut);
      return FadeTransition(
        opacity: fade,
        child: AnimatedBuilder(
          animation: naik,
          builder: (_, x) => Transform.translate(
            offset: Offset(0, 24 * (1 - naik.value)),
            child: x,
          ),
          child: c,
        ),
      );
    },
    child: KeyedSubtree(key: ValueKey(kunci), child: child),
  );
}

/// SPRING: widget membesar dari 0 ke 1 dengan fisika pegas (ikon dialog, centang).
class SpringIn extends StatefulWidget {
  final Widget child;
  final Duration delay;
  const SpringIn({super.key, required this.child, this.delay = Duration.zero});

  @override
  State<SpringIn> createState() => _SpringInState();
}

class _SpringInState extends State<SpringIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController.unbounded(
    vsync: this,
    value: 0,
  );

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.delay, () {
      if (mounted) _c.animateWith(SpringSimulation(AppMotion.pegas, 0, 1, 0));
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, child) => Transform.scale(
      scale: _c.value.clamp(0.0, 1.4).toDouble(),
      child: child,
    ),
    child: widget.child,
  );
}

/// SPRING: efek tekan. Mengecil saat disentuh, memantul kembali saat dilepas.
/// Memakai Listener sehingga tidak mengganggu tombol di dalamnya.
class SpringTap extends StatefulWidget {
  final Widget child;
  final double skala;
  const SpringTap({super.key, required this.child, this.skala = 0.96});

  @override
  State<SpringTap> createState() => _SpringTapState();
}

class _SpringTapState extends State<SpringTap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController.unbounded(
    vsync: this,
    value: 1,
  );

  void _ke(double target) => _c.animateWith(
    SpringSimulation(AppMotion.pegas, _c.value, target, _c.velocity),
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => _ke(widget.skala),
    onPointerUp: (_) => _ke(1),
    onPointerCancel: (_) => _ke(1),
    child: AnimatedBuilder(
      animation: _c,
      builder: (_, child) => Transform.scale(scale: _c.value, child: child),
      child: widget.child,
    ),
  );
}

/// STAGGER (springStaggerIn Stitch): geser naik 16px + skala 0.96 ke 1 + fade,
/// 360ms, jeda 40ms per urutan. Urutan dibatasi 12 agar daftar panjang tidak lambat.
class Reveal extends StatefulWidget {
  final int index;
  final Widget child;
  const Reveal({super.key, required this.index, required this.child});

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: AppMotion.stagger,
  );

  @override
  void initState() {
    super.initState();
    final urutan = widget.index > 12 ? 12 : widget.index;
    Future.delayed(AppMotion.jedaStagger * urutan, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, child) {
      final t = AppMotion.kurvaPegas.transform(_c.value); // boleh melampaui 1
      final o = Curves.easeOut.transform(_c.value); // fade tetap 0..1
      return Opacity(
        opacity: o,
        child: Transform.translate(
          offset: Offset(0, 16 * (1 - t)),
          child: Transform.scale(scale: 0.96 + 0.04 * t, child: child),
        ),
      );
    },
    child: widget.child,
  );
}

/// ANGKA (animateNumber Stitch): angka menghitung naik/turun ke nilai baru,
/// 280ms ease-out cubic. Teks di depan/belakang ("Rp ", " Item") diam.
class RollingText extends StatelessWidget {
  final String text;
  final TextStyle style;
  const RollingText(this.text, {super.key, required this.style});

  static final _pola = RegExp(r'^(\D*)([\d.]+)(\D*)$');

  /// Menulis angka dengan titik ribuan (hanya kalau teks aslinya memakai titik).
  static String _fmt(int n, bool titik) {
    final s = n.abs().toString();
    if (!titik) return s;
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
      b.write(s[i]);
    }
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    // Angka berlebar sama agar tidak bergoyang saat berubah
    final gaya = style.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final m = _pola.firstMatch(text);
    if (m == null) return Text(text, style: gaya);
    final awal = m.group(1)!, angka = m.group(2)!, akhir = m.group(3)!;
    final nilai = int.tryParse(angka.replaceAll('.', ''));
    if (nilai == null) return Text(text, style: gaya);
    final titik = angka.contains('.');
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: nilai.toDouble()),
      duration: AppMotion.angka,
      curve: Curves.easeOutCubic,
      builder: (_, v, _) =>
          Text('$awal${_fmt(v.round(), titik)}$akhir', style: gaya),
    );
  }
}

enum MorphState { diam, proses, sukses }

/// MORPH: tombol penuh menyusut jadi bulat (spinner), lalu jadi centang hijau.
class MorphButton extends StatelessWidget {
  final MorphState state;
  final String label;
  final IconData? ikon;
  final VoidCallback? onPressed;
  final bool redup; // tampil buram tapi tetap bisa ditekan

  const MorphButton({
    super.key,
    required this.state,
    required this.label,
    this.ikon,
    required this.onPressed,
    this.redup = false,
  });

  Widget _isi() {
    switch (state) {
      case MorphState.diam:
        return FittedBox(
          key: const ValueKey('diam'),
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (ikon != null) ...[
                Icon(ikon, size: 18, color: AppColors.onAmber),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: AppColors.onAmber,
                ),
              ),
            ],
          ),
        );
      case MorphState.proses:
        return const SizedBox(
          key: ValueKey('proses'),
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: AppColors.onAmber,
          ),
        );
      case MorphState.sukses:
        return const SpringIn(
          key: ValueKey('sukses'),
          child: Icon(Icons.check_rounded, color: Colors.white, size: 28),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final diam = state == MorphState.diam;
    return LayoutBuilder(
      builder: (context, c) {
        final penuh = c.maxWidth.isFinite ? c.maxWidth : 280.0;
        // Tinggi dikunci 52 agar tidak melebar memenuhi layar
        return SizedBox(
          height: 52,
          child: Center(
            child: SpringTap(
              child: AnimatedContainer(
                duration: AppMotion.layout,
                curve: AppMotion.kurvaPegas,
                width: diam ? penuh : 52,
                height: 52,
                decoration: BoxDecoration(
                  color: state == MorphState.sukses
                      ? const Color(0xFF1F6F4A)
                      : AppColors.amber.withAlpha(redup ? 115 : 255),
                  borderRadius: BorderRadius.circular(26),
                ),
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(26),
                    onTap: diam ? onPressed : null,
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: AppMotion.masuk,
                        reverseDuration: AppMotion.keluar,
                        child: _isi(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// SHARED ELEMENT: item yang diketuk tumbuh menjadi layar berikutnya (250ms).
/// Hanya tombol di dalam item yang membuka (panggil `buka`), bukan seluruh item.
class SharedOpen extends StatelessWidget {
  final Widget Function(BuildContext context, VoidCallback buka) tutup;
  final WidgetBuilder buka;
  final Color warna; // warna item sebelum dibuka
  final Color tengah; // warna saat tumbuh (samakan dengan item agar menyatu)
  final ShapeBorder bentuk;
  final double elevasi;
  final VoidCallback? onClosed;

  const SharedOpen({
    super.key,
    required this.tutup,
    required this.buka,
    this.warna = Colors.white,
    this.tengah = AppColors.bg,
    this.bentuk = const RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(24)),
    ),
    this.elevasi = 0,
    this.onClosed,
  });

  @override
  Widget build(BuildContext context) => OpenContainer<Object?>(
    transitionType: ContainerTransitionType.fadeThrough,
    transitionDuration: AppMotion.shared,
    tappable: false,
    closedElevation: elevasi,
    openElevation: 0,
    closedColor: warna,
    openColor: AppColors.bg,
    middleColor: tengah,
    closedShape: bentuk,
    onClosed: (_) => onClosed?.call(),
    // Material transparan: InkWell dan teks aman saat item sedang tumbuh
    closedBuilder: (c, open) =>
        Material(type: MaterialType.transparency, child: tutup(c, open)),
    openBuilder: (c, _) => buka(c),
  );
}

/// LAYOUT ANIMATION (FLIP Stitch): item meluncur ke slot baru saat daftar
/// disaring/berubah, tidak loncat. 260ms, kurva pegas.
class FlipGrid<T> extends StatelessWidget {
  final List<T> semua; // seluruh item (urutan tetap)
  final bool Function(T) tampil; // item yang lolos filter
  final Object Function(T) kunci; // id unik tiap item
  final Widget Function(T item, int urutan) bangun;
  final int kolom;
  final double jarak;
  final double rasio; // lebar / tinggi kartu

  const FlipGrid({
    super.key,
    required this.semua,
    required this.tampil,
    required this.kunci,
    required this.bangun,
    this.kolom = 2,
    this.jarak = 12,
    this.rasio = 0.78,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final w = (c.maxWidth - jarak * (kolom - 1)) / kolom;
      final h = w / rasio;
      final terlihat = semua.where(tampil).toList();
      final baris = (terlihat.length / kolom).ceil();
      final tinggi = baris == 0 ? 0.0 : baris * h + (baris - 1) * jarak;
      return AnimatedContainer(
        duration: AppMotion.layout,
        curve: Curves.easeOutCubic,
        height: tinggi,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (var i = 0; i < terlihat.length; i++)
              AnimatedPositioned(
                key: ValueKey(kunci(terlihat[i])),
                duration: AppMotion.layout,
                curve: AppMotion.kurvaPegas,
                left: (i % kolom) * (w + jarak),
                top: (i ~/ kolom) * (h + jarak),
                width: w,
                height: h,
                child: bangun(terlihat[i], i),
              ),
          ],
        ),
      );
    },
  );
}

/// ANGKA GESER: angka bulat bergeser vertikal saat berubah.
/// Bertambah: angka baru naik dari bawah. Berkurang: turun dari atas.
class SlideNumber extends StatefulWidget {
  final int value;
  final TextStyle style;
  const SlideNumber(this.value, {super.key, required this.style});

  @override
  State<SlideNumber> createState() => _SlideNumberState();
}

class _SlideNumberState extends State<SlideNumber> {
  int _arah = 1; // 1 = naik (bertambah), -1 = turun (berkurang)

  @override
  void didUpdateWidget(covariant SlideNumber old) {
    super.didUpdateWidget(old);
    // Tentukan arah geser dari perbandingan nilai lama dan baru
    if (widget.value != old.value) _arah = widget.value > old.value ? 1 : -1;
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: AppMotion.angka,
    transitionBuilder: (child, anim) {
      final masuk = child.key == ValueKey(widget.value); // angka baru?
      // Angka baru datang dari arah _arah, angka lama pergi ke arah sebaliknya
      final dy = (masuk ? 1 : -1) * _arah * 0.6;
      return FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: Offset(0, dy),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
          child: child,
        ),
      );
    },
    child: Text(
      '${widget.value}',
      key: ValueKey(widget.value),
      // Angka berlebar sama agar tidak bergoyang
      style: widget.style.copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    ),
  );
}
