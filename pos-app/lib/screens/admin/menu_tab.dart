import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api_helper.dart';
import '../../core/format.dart';
import '../../theme/app_theme.dart';
import '../../widgets/admin_widgets.dart';
import '../../widgets/app_dialog.dart';

/// Tab Menu: semua menu (termasuk nonaktif); tambah, ubah, hapus, gambar.
class MenuTab extends StatelessWidget {
  const MenuTab({super.key});

  /// Gambar kecil menu di kartu daftar, atau ikon kalau belum ada gambar.
  Widget _gambar(Map<String, dynamic> m) {
    final ikon = Container(
      color: AppColors.peach,
      child: const Icon(Icons.local_cafe_outlined, color: AppColors.navy),
    );
    final url = m['image_url'] as String?;
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 44,
        height: 44,
        child: url == null
            ? ikon
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => ikon,
              ),
      ),
    );
  }

  /// Form tambah (item == null) atau ubah menu. data[1] = daftar kategori.
  Future<void> _form(
    BuildContext context,
    Data data,
    Map<String, dynamic>? item,
  ) async {
    final kat = data[1];
    if (kat.isEmpty) {
      toastHasil(context, 'Belum ada kategori.', false);
      return;
    }
    final code = TextEditingController(text: '${item?['code'] ?? ''}');
    final name = TextEditingController(text: '${item?['name'] ?? ''}');
    final price = TextEditingController(
      text: item == null
          ? ''
          : double.parse('${item['price']}').toStringAsFixed(0),
    );
    final stock = TextEditingController(text: '${item?['stock'] ?? 0}');
    final minStock = TextEditingController(text: '${item?['min_stock'] ?? 0}');
    int? idKat = item?['category_id'] ?? kat.first['id'];
    bool track = item?['track_stock'] ?? false;
    bool aktif = item?['is_active'] ?? true;

    // Keadaan gambar di dalam form
    PlatformFile? lokal; // file yang baru dipilih
    String? url = item?['image_url']; // gambar tersimpan di server
    bool sibuk = false; // sedang mengunggah/menghapus gambar

    /// Pilih gambar. Mode Ubah: langsung diunggah. Mode Tambah: ditahan dulu,
    /// diunggah setelah menu tersimpan (id menu baru baru ada dari server).
    Future<void> pilih(void Function(VoidCallback) setS) async {
      final (f, err) = await pilihGambar();
      if (err != null) {
        if (context.mounted) toastHasil(context, err, false);
        return;
      }
      if (f == null) return; // dibatalkan
      if (item == null) {
        setS(() => lokal = f);
        return;
      }
      setS(() => sibuk = true);
      final (pesan, ok) = await kirimFile(
        '/products/${item['id']}/image',
        'image',
        f,
      );
      setS(() {
        sibuk = false;
        if (ok) {
          lokal = f; // tampilkan gambar baru langsung
          url = null;
        }
      });
      if (context.mounted) toastHasil(context, pesan, ok);
    }

    /// Hapus gambar (hanya mode Ubah): dialog, lalu DELETE ke server.
    Future<void> hapusGambar(void Function(VoidCallback) setS) async {
      final yakin = await tampilDialog(
        context,
        ikon: Icons.delete_outline,
        ikonWarna: AppColors.error,
        ikonLatar: AppColors.errorBg,
        judul: 'Hapus gambar?',
        pesan: 'Menu akan memakai ikon kategori.',
        tombol: 'Ya, Hapus',
        tombolBatal: 'Batal',
      );
      if (yakin != true) return;
      setS(() => sibuk = true);
      final (pesan, ok) = await kirimData(
        'DELETE',
        '/products/${item!['id']}/image',
        {},
      );
      setS(() {
        sibuk = false;
        if (ok) {
          lokal = null;
          url = null;
        }
      });
      if (context.mounted) toastHasil(context, pesan, ok);
    }

    final pesan = await tampilSheet(
      context,
      judul: item == null ? 'Tambah Menu' : 'Ubah Menu',
      teksHapus: 'Hapus Menu',
      isi: (setS) => [
        labelKolom('Gambar Menu'),
        PratinjauGambar(
          bytes: lokal?.bytes,
          url: url,
          sibuk: sibuk,
          ikon: Icons.local_cafe_outlined,
          onPilih: () => pilih(setS),
          // Hapus gambar hanya di mode Ubah
          onHapus: item == null ? null : () => hapusGambar(setS),
        ),
        const SizedBox(height: 14),
        kolomTeks(code, 'Kode Menu'),
        kolomTeks(name, 'Nama Menu'),
        labelKolom('Kategori'),
        DropdownButtonFormField<int>(
          initialValue: idKat,
          isExpanded: true,
          items: [
            for (final k in kat)
              DropdownMenuItem<int>(
                value: k['id'] as int,
                child: Text('${k['name']}'),
              ),
          ],
          onChanged: (v) => setS(() => idKat = v),
        ),
        const SizedBox(height: 14),
        kolomTeks(price, 'Harga', angka: true, prefix: 'Rp '),
        barisSwitch('Lacak Stok', track, (v) => setS(() => track = v)),
        if (track)
          Row(
            children: [
              Expanded(child: kolomTeks(stock, 'Stok', angka: true)),
              const SizedBox(width: 12),
              Expanded(child: kolomTeks(minStock, 'Stok Minimum', angka: true)),
            ],
          ),
        barisSwitch('Status Aktif', aktif, (v) => setS(() => aktif = v)),
        const SizedBox(height: 12),
      ],
      // Simpan: POST (tambah) atau PUT (ubah)
      onSimpan: () async {
        final (pesan, ok, id) = await kirimDataId(
          item == null ? 'POST' : 'PUT',
          item == null ? '/products' : '/products/${item['id']}',
          {
            'category_id': idKat,
            'code': code.text.trim(),
            'name': name.text.trim(),
            'price': angka(price.text),
            'track_stock': track,
            'stock': track ? (int.tryParse(stock.text) ?? 0) : 0,
            'min_stock': track ? (int.tryParse(minStock.text) ?? 0) : 0,
            'is_active': aktif,
          },
        );
        // Menu baru + gambar terpilih: unggah sekarang (id sudah ada)
        if (ok && item == null && lokal != null && id != null) {
          final (p2, ok2) = await kirimFile(
            '/products/$id/image',
            'image',
            lokal!,
          );
          if (!ok2) {
            return (
              '$pesan Gambar gagal diunggah ($p2). Unggah ulang lewat Ubah.',
              true,
            );
          }
        }
        return (pesan, ok);
      },
      // Hapus menu: hanya mode Ubah; server menolak (409) kalau sudah terjual
      onHapus: item == null
          ? null
          : () async {
              final yakin = await tampilDialog(
                context,
                ikon: Icons.delete_outline,
                ikonWarna: AppColors.error,
                ikonLatar: AppColors.errorBg,
                judul: 'Hapus menu?',
                pesan: 'Menu ${item['name']} akan dihapus permanen.',
                tombol: 'Ya, Hapus',
                tombolBatal: 'Batal',
              );
              if (yakin != true) return null;
              return kirimData('DELETE', '/products/${item['id']}', {});
            },
    );
    if (pesan != null && context.mounted) toastHasil(context, pesan, true);
  }

  @override
  Widget build(BuildContext context) => DaftarAdmin(
    paths: const ['/products', '/categories'],
    teksTambah: 'Tambah Menu',
    kosong: 'Belum ada menu.',
    kartu: (m, buka) => KartuBaris(
      depan: _gambar(m),
      judul: '${m['name']}',
      sub:
          '${m['code']} · ${rupiah(double.parse('${m['price']}'))}'
          '${m['track_stock'] == true ? ' · stok ${m['stock']}' : ''}',
      lencana: m['is_active'] == true ? null : 'Nonaktif',
      onTap: buka,
    ),
    onForm: (data, m) => _form(context, data, m),
  );
}
