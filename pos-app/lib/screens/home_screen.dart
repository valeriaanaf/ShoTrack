import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'dart:async';

import '../core/api_client.dart';
import '../core/format.dart';
import '../models/models.dart' show Product;
import '../providers/auth_provider.dart';
import '../providers/catalog_provider.dart';
import '../providers/shift_provider.dart';
import '../theme/app_theme.dart';
import '../theme/motion.dart';
import '../widgets/app_bottom_bar.dart';
import '../widgets/app_dialog.dart';
import 'admin_screen.dart';
import 'close_shift_screen.dart';
import 'history_screen.dart';
import 'open_shift_screen.dart';
import 'report_screen.dart';
import 'transaction_screen.dart';

/// Kerangka utama: isi layar + bottom bar sesuai peran.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  Timer? _timer;
  bool _dialogTampil = false;
  bool _blokirSudah = false;

  @override
  void initState() {
    super.initState();
    // Muat data setelah layar pertama selesai dibangun
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      context.read<CatalogProvider>().load();
      if (!context.read<AuthProvider>().isAdmin) {
        await context.read<ShiftProvider>().load();
        _cekDurasi(); // popup kalau shift sudah 12/13 jam
      }
    });
    // Lewat batas saat aplikasi terbuka: dicek tiap 5 menit
    _timer = Timer.periodic(const Duration(minutes: 5), (_) => _cekDurasi());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Kembali dari transaksi / buka shift: segarkan stok dan status shift.
  Future<void> _setelahKembali() async {
    if (!mounted) return;
    context.read<CatalogProvider>().load();
    await context.read<ShiftProvider>().load();
    _cekDurasi();
  }

  /// Membuka layar Tutup Shift, lalu menyegarkan data saat kembali.
  void _tutupShift() {
    Navigator.push(
      context,
      AppRoute(const CloseShiftScreen()),
    ).then((_) => _setelahKembali());
  }

  /// Cek lama shift (khusus kasir): 12 jam = tanya, 13 jam = blokir.
  Future<void> _cekDurasi() async {
    if (!mounted || _dialogTampil) return;
    if (context.read<AuthProvider>().isAdmin) return;
    final s = context.read<ShiftProvider>();
    if (!s.terblokir) _blokirSudah = false; // shift sudah normal / berganti
    if (s.terblokir) {
      if (_blokirSudah) return; // sudah diberi tahu, jangan ulang tiap 5 menit
      _blokirSudah = true;
      await _dialogBlokir();
    } else if (s.perluTanya) {
      _dialogTampil = true;
      final masih = await tampilDialog(
        context,
        ikon: Icons.schedule_rounded,
        judul: 'Shift masih sama?',
        pesan:
            'Shift sudah berjalan lebih dari ${s.jamPeringatan.toStringAsFixed(0)} jam. Lanjutkan atau tutup shift sekarang?',
        tombol: 'Ya, Masih Sama',
        tombolBatal: 'Tutup Shift',
        bisaDitutup: false,
      );
      _dialogTampil = false;
      if (!mounted) return;
      if (masih == true) s.jawabMasihSama(); // tidak ditanya lagi
      if (masih == false) _tutupShift();
    }
  }

  /// Dialog shift terlalu lama (13 jam): arahkan ke Tutup Shift.
  Future<void> _dialogBlokir() async {
    if (_dialogTampil) return;
    _dialogTampil = true;
    final tutup = await tampilDialog(
      context,
      ikon: Icons.timer_off_outlined,
      ikonWarna: AppColors.error,
      ikonLatar: AppColors.errorBg,
      judul: 'Shift terlalu lama',
      pesan: 'Shift sudah berjalan lebih dari 13 jam. Tutup shift dan buka shift baru untuk melanjutkan transaksi.',
      tombol: 'Tutup Shift',
      tombolBatal: 'Nanti',
    );
    _dialogTampil = false;
    if (tutup == true && mounted) _tutupShift();
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<AuthProvider>().isAdmin;
    final shift = context.watch<ShiftProvider>();
    final Widget isi;
    if (_tab == 0) {
      isi = _Beranda(
        onLaporan: () => setState(() => _tab = 2), // admin: tab Laporan
        onKelola: () => setState(() => _tab = 3), // admin: tab Kelola Data
      );
    } else if (admin) {
      // Admin: 1 = Riwayat, 2 = Laporan, 3 = Kelola Data
      isi = switch (_tab) {
        1 => const HistoryScreen(),
        2 => const ReportScreen(),
        _ => const AdminScreen(),
      };
    } else {
      isi = const HistoryScreen(); // kasir: tab 1 = Riwayat
    }
    return Scaffold(
      body: SafeArea(
        bottom: false,
        // Pindah tab: isi lama memudar keluar (150ms), isi baru masuk (250ms)
        child: AnimatedSwitcher(
          duration: AppMotion.masuk,
          reverseDuration: AppMotion.keluar,
          child: KeyedSubtree(key: ValueKey(_tab), child: isi),
        ),
      ),
      bottomNavigationBar: AppBottomBar(
        admin: admin,
        index: _tab,
        onTap: (i) => setState(() => _tab = i),
        // Tombol +: transaksi baru kalau shift aktif, kalau belum buka shift
        plusBuka: (_) =>
            shift.aktif ? const TransactionScreen() : const OpenShiftScreen(),
        onPlusClosed: _setelahKembali,
        plusTahan: () {
          if (!context.read<ShiftProvider>().terblokir) return false;
          _dialogBlokir();
          return true;
        },
      ),
    );
  }
}

/// Isi tab Beranda (kasir dan admin).
class _Beranda extends StatefulWidget {
  final VoidCallback onLaporan, onKelola;
  const _Beranda({required this.onLaporan, required this.onKelola});

  @override
  State<_Beranda> createState() => _BerandaState();
}

class _BerandaState extends State<_Beranda> {
  double? _omzet; // omzet hari ini (khusus admin)

  @override
  void initState() {
    super.initState();
    if (context.read<AuthProvider>().isAdmin) _muatOmzet();
  }

  /// GET /reports/sales?period=daily
  Future<void> _muatOmzet() async {
    try {
      final res = await ApiClient.instance.dio.get(
        '/reports/sales',
        queryParameters: {'period': 'daily'},
      );
      if (res.statusCode == 200 && mounted) {
        setState(() => _omzet = (res.data['total_sales'] as num).toDouble());
      }
    } catch (_) {}
  }

  /// Tarik layar ke bawah untuk menyegarkan.
  Future<void> _refresh() async {
    await context.read<CatalogProvider>().load();
    if (!mounted) return;
    if (context.read<AuthProvider>().isAdmin) {
      await _muatOmzet();
    } else {
      await context.read<ShiftProvider>().load();
    }
  }

  /// Konfirmasi keluar akun.
  Future<void> _keluar() async {
    final ok = await tampilDialog(
      context,
      ikon: Icons.logout_rounded,
      judul: 'Keluar dari akun?',
      pesan: 'Kamu perlu login lagi untuk melanjutkan.',
      tombol: 'Ya, Keluar',
      tombolBatal: 'Batal',
    );
    if (ok == true && mounted) context.read<AuthProvider>().logout();
  }

  /// Membuka layar, lalu menyegarkan status shift saat kembali.
  void _buka(Widget layar) {
    Navigator.push(context, AppRoute(layar)).then((_) {
      if (!mounted) return;
      context.read<ShiftProvider>().load();
      context.read<CatalogProvider>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final shift = context.watch<ShiftProvider>();
    final cat = context.watch<CatalogProvider>();
    final admin = auth.isAdmin;
    final outlet = cat.store?['store_name'] ?? '28 Coffee';

    // Menu yang dilacak stoknya, stok terendah di atas
    final tracked = cat.products.where((p) => p.trackStock).toList()
      ..sort((a, b) => a.stock.compareTo(b.stock));
    final menipis = tracked.where((p) => p.stock <= p.minStock).length;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              // Sapaan + tombol Keluar
              Reveal(
                index: 0,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text.rich(
                            TextSpan(
                              style: AppText.title.copyWith(fontSize: 24),
                              children: [
                                const TextSpan(text: 'Halo, '),
                                TextSpan(
                                  text: '${auth.user?['name']}',
                                  style: const TextStyle(
                                    color: AppColors.orange,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            'Peran: ${auth.user?['role']} · $outlet',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                    FilledButton(
                      onPressed: _keluar,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.peach,
                        foregroundColor: AppColors.navy,
                        minimumSize: const Size(0, 34),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        textStyle: const TextStyle(fontSize: 12),
                      ),
                      child: const Text('Keluar'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Kartu hero: ringkasan penjualan (admin) / status shift (kasir)
              Reveal(
                index: 1,
                child: admin
                    ? _hero(
                        label: 'Ringkasan Penjualan',
                        chip: 'Hari Ini',
                        kecil: 'Total Omzet',
                        nilai: _omzet == null ? '-' : rupiah(_omzet!),
                        besar: true,
                        tombol: 'Lihat Laporan',
                        onTap: widget.onLaporan,
                      )
                    : shift.aktif
                    ? _hero(
                        label: 'Shift Aktif',
                        chip: DateFormat('dd/MM/yyyy HH:mm')
                            .format(shift.openedAt!),
                        kecil: 'Kas Awal',
                        nilai: rupiah(shift.openingCash),
                        besar: true,
                        tombol: 'Tutup Shift',
                        onTap: () => _buka(const CloseShiftScreen()),
                      )
                    : _hero(
                        label: 'Status Shift',
                        chip: 'Tutup',
                        nilai: 'Belum ada shift yang dibuka.',
                        besar: false,
                        tombol: 'Buka Shift',
                        onTap: () => _buka(const OpenShiftScreen()),
                      ),
              ),
              const SizedBox(height: 20),

              // Judul bagian stok
              Reveal(
                index: 2,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      admin ? 'Peringatan Stok' : 'Pantauan Stok',
                      style: AppText.title.copyWith(fontSize: 18),
                    ),
                    Text(
                      '${tracked.length} Menu Dilacak',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSoft,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Reveal(
                index: 3,
                child: Row(
                  children: [
                    Expanded(
                      child: _tile(
                        'Stok Menipis',
                        '$menipis Menu',
                        'Segera restock',
                        AppColors.errorBg,
                        const Color(0xFF7F1D1D),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _tile(
                        'Stok Aman',
                        '${tracked.length - menipis} Menu',
                        'Siap dijual',
                        AppColors.peach,
                        AppColors.navy,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // Baris stok muncul mengalir, jeda 40ms per baris
              for (final (i, p) in tracked.take(5).indexed)
                Reveal(
                  key: ValueKey(p.id),
                  index: 4 + i,
                  child: _barisStok(p, admin),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Kartu hero navy dengan satu tombol amber. Angka besar bergulir saat berubah.
  Widget _hero({
    required String label,
    required String chip,
    String? kecil,
    required String nilai,
    required bool besar,
    required String tombol,
    required VoidCallback onTap,
  }) {
    final gaya = AppText.title.copyWith(
      color: Colors.white,
      fontSize: besar ? 28 : 18,
    );
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.navy,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF3D6473),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  chip,
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (kecil != null)
                      Text(
                        kecil,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    besar
                        ? RollingText(nilai, style: gaya)
                        : Text(nilai, style: gaya),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: onTap,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(
                    0,
                    40,
                  ), // wajib: tema memakai lebar penuh
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                ),
                child: Text(tombol),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Kotak ringkasan stok (Menipis / Aman).
  Widget _tile(String judul, String nilai, String sub, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(judul, style: TextStyle(color: fg, fontSize: 12)),
          const SizedBox(height: 8),
          Text(nilai, style: AppText.title.copyWith(color: fg, fontSize: 20)),
          const SizedBox(height: 8),
          Text(sub, style: TextStyle(color: fg, fontSize: 11)),
        ],
      ),
    );
  }

  /// Satu baris menu: nama, kode, sisa stok, dan lencana status.
  Widget _barisStok(Product p, bool admin) {
    final rendah = p.stock <= p.minStock;
    Widget lencana(String t, Color bg, Color fg) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(t, style: TextStyle(color: fg, fontSize: 11)),
    );
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.name,
                  style: AppText.title.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${p.code} · Sisa ${p.stock}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSoft,
                  ),
                ),
              ],
            ),
          ),
          if (rendah && admin)
            // Admin: ketuk untuk ke Kelola Data (tab Stok)
            GestureDetector(
              onTap: widget.onKelola,
              child: lencana(
                'Tambah Stok',
                AppColors.errorBg,
                const Color(0xFF7F1D1D),
              ),
            )
          else if (rendah)
            lencana('Menipis', AppColors.errorBg, const Color(0xFF7F1D1D))
          else
            lencana('Aman', AppColors.peach, AppColors.navy),
        ],
      ),
    );
  }
}
