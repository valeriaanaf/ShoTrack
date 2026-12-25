import 'package:material_ui/material_ui.dart';

import 'dart:typed_data';

import '../../theme/app_theme.dart';
import '../../core/api_client.dart';
import '../../core/api_helper.dart';
import '../../theme/motion.dart';
import '../../widgets/admin_widgets.dart';
import '../../widgets/error_retry.dart';

/// Tab Outlet: identitas outlet untuk struk, Wi-Fi, pajak.
/// (Unggah gambar QRIS ditambahkan di langkah 6b.)
class SettingTab extends StatefulWidget {
  const SettingTab({super.key});

  @override
  State<SettingTab> createState() => _SettingTabState();
}

class _SettingTabState extends State<SettingTab> {
  // kolom di tabel settings -> label di layar
  static const _kolom = {
    'store_name': 'Nama Outlet',
    'address': 'Alamat',
    'phone': 'Telepon',
    'wifi_name': 'Nama Wi-Fi',
    'wifi_password': 'Password Wi-Fi',
    'tax_percent': 'Persentase Pajak (%)',
    'receipt_footer': 'Kalimat Penutup Struk',
  };
  final _c = {for (final k in _kolom.keys) k: TextEditingController()};
  MorphState _morph = MorphState.diam;
  bool _loading = true;
  String? _error;
  String? _qrisUrl; // alamat gambar QRIS tersimpan di server
  Uint8List? _qrisBytes; // QRIS yang baru diunggah (langsung ditampilkan)
  bool _qrisSibuk = false; // sedang mengunggah

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// GET /settings lalu mengisi semua kolom.
  Future<void> _muat() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    String? err;
    try {
      final r = await ApiClient.instance.dio.get('/settings');
      if (r.statusCode == 200) {
        final s = Map<String, dynamic>.from(r.data);
        for (final k in _c.keys) {
          _c[k]!.text = '${s[k] ?? ''}';
        }
        final t = double.tryParse('${s['tax_percent']}'); // "10.00" -> "10"
        _c['tax_percent']!.text = t == null
            ? ''
            : (t % 1 == 0 ? t.toStringAsFixed(0) : '$t');
        _qrisUrl = s['qris_url'] as String?; // null = belum diunggah
      } else {
        err = 'Gagal memuat pengaturan.';
      }
    } catch (_) {
      err = 'Tidak bisa terhubung ke server.';
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = err;
    });
  }

  /// PUT /settings: spinner, centang, lalu toast hasil.
  Future<void> _simpan() async {
    if (_morph != MorphState.diam) return;
    setState(() => _morph = MorphState.proses);
    final d = {for (final e in _c.entries) e.key: e.value.text.trim()};
    final (pesan, ok) = await kirimData('PUT', '/settings', {
      ...d,
      // pajak kosong = tanpa pajak (null di database)
      'tax_percent': d['tax_percent']!.isEmpty
          ? null
          : double.tryParse(d['tax_percent']!),
    });
    if (!mounted) return;
    if (ok) {
      setState(() => _morph = MorphState.sukses);
      await Future.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;
    }
    setState(() => _morph = MorphState.diam);
    toastHasil(context, pesan, ok);
  }

  /// Pilih gambar QRIS lalu langsung diunggah (POST /settings/qris).
  Future<void> _unggahQris() async {
    final (f, err) = await pilihGambar();
    if (!mounted) return;
    if (err != null) {
      toastHasil(context, err, false);
      return;
    }
    if (f == null) return; // dibatalkan
    setState(() => _qrisSibuk = true);
    final (pesan, ok) = await kirimFile('/settings/qris', 'qris', f);
    if (!mounted) return;
    setState(() {
      _qrisSibuk = false;
      if (ok) _qrisBytes = f.bytes; // tampilkan QRIS baru langsung
    });
    toastHasil(context, pesan, ok);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) return ErrorRetry(pesan: _error!, onRetry: _muat);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Reveal(
              index: 0,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      for (final e in _kolom.entries)
                        kolomTeks(
                          _c[e.key]!,
                          e.value,
                          desimal: e.key == 'tax_percent',
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Reveal(
              index: 1,
              child: MorphButton(
                state: _morph,
                label: 'Simpan Pengaturan',
                onPressed: _simpan,
              ),
            ),
            const SizedBox(height: 16),
            // Kartu QRIS: pratinjau + unggah/ganti (langsung terunggah)
            Reveal(
              index: 2,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'QRIS Pembayaran',
                        style: AppText.title.copyWith(fontSize: 16),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Gambar ini tampil di layar pembayaran QRIS kasir.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSoft,
                        ),
                      ),
                      const SizedBox(height: 14),
                      PratinjauGambar(
                        bytes: _qrisBytes,
                        url: _qrisUrl,
                        sibuk: _qrisSibuk,
                        ikon: Icons.qr_code_2,
                        tinggi: 220,
                        fit: BoxFit.contain, // QRIS tidak boleh terpotong
                        onPilih: _unggahQris,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
