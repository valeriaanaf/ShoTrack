import 'package:material_ui/material_ui.dart';

import '../../core/api_helper.dart';
import '../../core/format.dart';
import '../../theme/app_theme.dart';
import '../../widgets/admin_widgets.dart';
import '../../widgets/app_dialog.dart';

/// Tab Diskon: tambah, ubah, hapus diskon (persen atau nominal).
class DiscountTab extends StatelessWidget {
  const DiscountTab({super.key});

  /// Form tambah (item == null) atau ubah diskon.
  Future<void> _form(BuildContext context, Map<String, dynamic>? item) async {
    final name = TextEditingController(text: '${item?['name'] ?? ''}');
    final value = TextEditingController(
      text: item == null
          ? ''
          : double.parse('${item['value']}').toStringAsFixed(0),
    );
    String type = item?['type'] ?? 'persen';
    bool aktif = item?['is_active'] ?? true;

    final pesan = await tampilSheet(
      context,
      judul: item == null ? 'Tambah Diskon' : 'Ubah Diskon',
      teksHapus: 'Hapus Diskon',
      isi: (setS) => [
        kolomTeks(name, 'Nama Diskon'),
        labelKolom('Jenis Diskon'),
        DropdownButtonFormField<String>(
          initialValue: type,
          isExpanded: true,
          items: const [
            DropdownMenuItem(value: 'persen', child: Text('Persen (%)')),
            DropdownMenuItem(value: 'nominal', child: Text('Nominal (Rp)')),
          ],
          onChanged: (v) => setS(() => type = v!),
        ),
        const SizedBox(height: 14),
        kolomTeks(
          value,
          'Nilai Diskon',
          angka: true,
          prefix: type == 'nominal' ? 'Rp ' : null,
        ),
        barisSwitch('Status Aktif', aktif, (v) => setS(() => aktif = v)),
        const SizedBox(height: 12),
      ],
      onSimpan: () => kirimData(
        item == null ? 'POST' : 'PUT',
        item == null ? '/discounts' : '/discounts/${item['id']}',
        {
          'name': name.text.trim(),
          'type': type,
          'value': angka(value.text),
          'is_active': aktif,
        },
      ),
      onHapus: item == null
          ? null
          : () async {
              final yakin = await tampilDialog(
                context,
                ikon: Icons.delete_outline,
                ikonWarna: AppColors.error,
                ikonLatar: AppColors.errorBg,
                judul: 'Hapus diskon?',
                pesan:
                    'Diskon ${item['name']} akan dihapus. Transaksi lama tetap aman.',
                tombol: 'Ya, Hapus',
                tombolBatal: 'Batal',
              );
              if (yakin != true) return null;
              return kirimData('DELETE', '/discounts/${item['id']}', {});
            },
    );
    if (pesan != null && context.mounted) toastHasil(context, pesan, true);
  }

  @override
  Widget build(BuildContext context) => DaftarAdmin(
    paths: const ['/discounts'],
    teksTambah: 'Tambah Diskon',
    kosong: 'Belum ada diskon.',
    kartu: (d, buka) => KartuBaris(
      depan: ikonBulat(Icons.sell_outlined),
      judul: '${d['name']}',
      sub: d['type'] == 'persen'
          ? '${double.parse('${d['value']}').toStringAsFixed(0)}%'
          : rupiah(double.parse('${d['value']}')),
      lencana: d['is_active'] == true ? null : 'Nonaktif',
      onTap: buka,
    ),
    onForm: (data, d) => _form(context, d),
  );
}
