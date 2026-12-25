import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'dart:typed_data';

import '../core/api_helper.dart';
import '../theme/app_theme.dart';
import '../theme/motion.dart';
import 'app_toast.dart';
import 'error_retry.dart';

/// Hasil muat: satu daftar per endpoint di `paths`.
typedef Data = List<Daftar>;

/// Toast hasil aksi: hijau kalau berhasil, merah kalau gagal.
void toastHasil(BuildContext c, String pesan, bool ok) => tampilToast(
  c,
  judul: ok ? 'Berhasil' : 'Gagal',
  sub: pesan,
  ikon: ok ? Icons.check_rounded : Icons.priority_high_rounded,
  warna: ok ? const Color(0xFF1F6F4A) : AppColors.error,
);

/// Label kecil di atas kolom input.
Widget labelKolom(String t) => Padding(
  padding: const EdgeInsets.only(bottom: 6),
  child: Text(
    t,
    style: const TextStyle(fontSize: 12, color: AppColors.textSoft),
  ),
);

/// Kolom teks berlabel. angka = hanya digit, desimal = digit dan titik.
Widget kolomTeks(
  TextEditingController c,
  String label, {
  bool angka = false,
  bool desimal = false,
  bool sembunyi = false,
  String? prefix,
  String? hint,
}) => Padding(
  padding: const EdgeInsets.only(bottom: 14),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      labelKolom(label),
      TextField(
        controller: c,
        obscureText: sembunyi,
        keyboardType: angka || desimal ? TextInputType.number : null,
        inputFormatters: [
          if (angka) FilteringTextInputFormatter.digitsOnly,
          if (desimal) FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
        ],
        decoration: InputDecoration(prefixText: prefix, hintText: hint),
      ),
    ],
  ),
);

/// Baris teks + saklar (Lacak Stok, Status Aktif, dan sebagainya).
Widget barisSwitch(String t, bool v, ValueChanged<bool> onChanged) => Padding(
  padding: const EdgeInsets.only(bottom: 6),
  child: Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(t),
      Switch(value: v, onChanged: onChanged),
    ],
  ),
);

/// Ikon bulat peach untuk bagian kiri kartu baris.
Widget ikonBulat(IconData i) => Container(
  width: 44,
  height: 44,
  decoration: const BoxDecoration(
    color: AppColors.peach,
    shape: BoxShape.circle,
  ),
  child: Icon(i, color: AppColors.navy, size: 22),
);

/// Kartu satu baris data (menu, diskon, pengguna, stok). Ketuk = buka form.
class KartuBaris extends StatelessWidget {
  final Widget? depan; // ikon / gambar di kiri
  final String judul, sub;
  final String? lencana; // contoh: Nonaktif, Menipis (merah muda)
  final VoidCallback onTap;

  const KartuBaris({
    super.key,
    this.depan,
    required this.judul,
    required this.sub,
    this.lencana,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: SpringTap(
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                if (depan != null) ...[depan!, const SizedBox(width: 12)],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        judul,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.title.copyWith(fontSize: 15),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSoft,
                        ),
                      ),
                    ],
                  ),
                ),
                if (lencana != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.errorBg,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      lencana!,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF7F1D1D),
                      ),
                    ),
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
    ),
  );
}

/// Membuka form dalam bottom sheet. Mengembalikan pesan sukses (String)
/// kalau tersimpan/terhapus, atau null kalau sheet ditutup tanpa aksi.
/// isi        : kolom form; setS dipakai untuk memperbarui saklar/dropdown
/// onSimpan   : kirim ke server, mengembalikan (pesan, berhasil)
/// onHapus    : (opsional, mode ubah) null = dibatalkan di dialog konfirmasi
Future<String?> tampilSheet(
  BuildContext context, {
  required String judul,
  required List<Widget> Function(void Function(VoidCallback) setS) isi,
  required Future<(String, bool)> Function() onSimpan,
  Future<(String, bool)?> Function()? onHapus,
  String teksHapus = 'Hapus',
}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: Colors.white,
  constraints: const BoxConstraints(maxWidth: 480),
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
  ),
  builder: (_) => _SheetForm(
    judul: judul,
    isi: isi,
    onSimpan: onSimpan,
    onHapus: onHapus,
    teksHapus: teksHapus,
  ),
);

class _SheetForm extends StatefulWidget {
  final String judul, teksHapus;
  final List<Widget> Function(void Function(VoidCallback) setS) isi;
  final Future<(String, bool)> Function() onSimpan;
  final Future<(String, bool)?> Function()? onHapus;

  const _SheetForm({
    required this.judul,
    required this.isi,
    required this.onSimpan,
    required this.onHapus,
    required this.teksHapus,
  });

  @override
  State<_SheetForm> createState() => _SheetFormState();
}

class _SheetFormState extends State<_SheetForm> {
  MorphState _morph = MorphState.diam; // tombol simpan
  String? _error; // pesan gagal dari server, tampil di dalam sheet

  /// Simpan: spinner, lalu centang, lalu sheet menutup membawa pesan sukses.
  Future<void> _simpan() async {
    if (_morph != MorphState.diam) return; // abaikan tekan ganda
    setState(() {
      _morph = MorphState.proses;
      _error = null;
    });
    final (pesan, ok) = await widget.onSimpan();
    if (!mounted) return;
    if (!ok) {
      setState(() {
        _morph = MorphState.diam;
        _error = pesan;
      });
      return;
    }
    setState(() => _morph = MorphState.sukses);
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    Navigator.pop(context, pesan);
  }

  /// Hapus: dialog konfirmasi ada di onHapus (null = dibatalkan).
  Future<void> _hapus() async {
    final r = await widget.onHapus!();
    if (r == null || !mounted) return;
    if (r.$2) {
      Navigator.pop(context, r.$1);
    } else {
      setState(() => _error = r.$1); // contoh: menu sudah dipakai transaksi
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    // naik mengikuti keyboard
    padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.judul, style: AppText.title.copyWith(fontSize: 20)),
          const SizedBox(height: 16),
          ...widget.isi(setState),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _error!,
                style: const TextStyle(color: AppColors.error),
              ),
            ),
          MorphButton(state: _morph, label: 'Simpan', onPressed: _simpan),
          if (widget.onHapus != null)
            TextButton(
              onPressed: _morph == MorphState.diam ? _hapus : null,
              child: Text(
                widget.teksHapus,
                style: const TextStyle(color: AppColors.error),
              ),
            ),
        ],
      ),
    ),
  );
}

/// Daftar admin serbaguna: memuat data, menampilkan kartu, tombol tambah,
/// tarik untuk segarkan, Coba lagi. Setelah form ditutup, daftar dimuat ulang.
class DaftarAdmin extends StatefulWidget {
  final List<String> paths; // endpoint GET; data[0] = daftar utama
  final String? teksTambah; // null = tanpa tombol tambah
  final String kosong; // teks saat daftar kosong
  final bool Function(Map<String, dynamic>)? saring; // filter daftar utama
  final Widget Function(Map<String, dynamic> item, VoidCallback buka) kartu;
  final Future<void> Function(Data data, Map<String, dynamic>? item) onForm;

  const DaftarAdmin({
    super.key,
    required this.paths,
    this.teksTambah,
    required this.kosong,
    this.saring,
    required this.kartu,
    required this.onForm,
  });

  @override
  State<DaftarAdmin> createState() => _DaftarAdminState();
}

class _DaftarAdminState extends State<DaftarAdmin> {
  Data _data = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  /// Memuat semua endpoint sekaligus. senyap = tanpa spinner.
  Future<void> _muat({bool senyap = false}) async {
    if (!senyap) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    final hasil = await Future.wait(widget.paths.map(ambilDaftar));
    String? err;
    final data = <Daftar>[];
    for (final (d, e) in hasil) {
      if (d == null) {
        err = e;
      } else {
        data.add(d);
      }
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = err;
      if (err == null) _data = data;
    });
  }

  /// Buka form (item null = tambah), lalu muat ulang tanpa spinner.
  Future<void> _buka(Map<String, dynamic>? item) async {
    await widget.onForm(_data, item);
    if (mounted) _muat(senyap: true);
  }

  @override
  Widget build(BuildContext context) {
    final siap = !_loading && _error == null;
    final Widget isi;
    if (_loading) {
      isi = const Center(child: CircularProgressIndicator());
    } else if (_error != null) {
      isi = ErrorRetry(pesan: _error!, onRetry: _muat);
    } else {
      final daftar = _data[0].where(widget.saring ?? (_) => true).toList();
      isi = RefreshIndicator(
        onRefresh: () => _muat(senyap: true),
        child: daftar.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 64),
                    child: Center(
                      child: Text(
                        widget.kosong,
                        style: const TextStyle(color: AppColors.textSoft),
                      ),
                    ),
                  ),
                ],
              )
            : ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
                itemCount: daftar.length,
                itemBuilder: (_, i) => Reveal(
                  key: ValueKey(daftar[i]['id']),
                  index: i,
                  child: widget.kartu(daftar[i], () => _buka(daftar[i])),
                ),
              ),
      );
    }
    return Scaffold(
      floatingActionButton: siap && widget.teksTambah != null
          ? FloatingActionButton.extended(
              onPressed: () => _buka(null),
              backgroundColor: AppColors.amber,
              foregroundColor: AppColors.onAmber,
              icon: const Icon(Icons.add),
              label: Text(widget.teksTambah!),
            )
          : null,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: isi,
        ),
      ),
    );
  }
}

/// Kotak pratinjau gambar + tombol Pilih/Ganti (+ Hapus kalau onHapus diisi).
/// Prioritas tampil: bytes (baru dipilih) lalu url (tersimpan di server) lalu ikon.
class PratinjauGambar extends StatelessWidget {
  final Uint8List? bytes;
  final String? url;
  final bool sibuk; // true = spinner, tombol nonaktif
  final VoidCallback onPilih;
  final VoidCallback? onHapus;
  final IconData ikon; // pengganti saat belum ada gambar
  final double tinggi;
  final BoxFit fit;

  const PratinjauGambar({
    super.key,
    this.bytes,
    this.url,
    this.sibuk = false,
    required this.onPilih,
    this.onHapus,
    this.ikon = Icons.image_outlined,
    this.tinggi = 140,
    this.fit = BoxFit.cover,
  });

  bool get _ada => bytes != null || url != null;

  @override
  Widget build(BuildContext context) {
    final placeholder = Center(
      child: Icon(ikon, size: 40, color: const Color(0x801B4353)),
    );
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Container(
            height: tinggi,
            width: double.infinity,
            color: AppColors.field,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (bytes != null)
                  Image.memory(bytes!, fit: fit)
                else if (url != null)
                  Image.network(
                    url!,
                    fit: fit,
                    errorBuilder: (_, _, _) => placeholder,
                  )
                else
                  placeholder,
                // Selubung putih + spinner saat mengunggah/menghapus
                if (sibuk)
                  Container(
                    color: Colors.white70,
                    child: const Center(child: CircularProgressIndicator()),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: sibuk ? null : onPilih,
                icon: const Icon(Icons.upload_outlined, size: 18),
                label: Text(_ada ? 'Ganti Gambar' : 'Pilih Gambar'),
                style: OutlinedButton.styleFrom(
                  shape: const StadiumBorder(),
                  foregroundColor: AppColors.navy,
                  side: const BorderSide(color: AppColors.line),
                ),
              ),
            ),
            if (_ada && onHapus != null)
              TextButton(
                onPressed: sibuk ? null : onHapus,
                child: const Text(
                  'Hapus',
                  style: TextStyle(color: AppColors.error),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
