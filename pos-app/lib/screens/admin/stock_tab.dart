import 'package:material_ui/material_ui.dart';

import '../../core/api_helper.dart';
import '../../widgets/admin_widgets.dart';

/// Tab Stok: menu yang dilacak stoknya; ketuk menu untuk mencatat stok masuk.
class StockTab extends StatelessWidget {
  const StockTab({super.key});

  /// Form stok masuk untuk satu menu (POST /stock-in).
  Future<void> _form(BuildContext context, Map<String, dynamic> m) async {
    final qty = TextEditingController();
    final note = TextEditingController();

    final pesan = await tampilSheet(
      context,
      judul: 'Stok Masuk · ${m['name']}',
      isi: (_) => [
        Text('Stok sekarang: ${m['stock']}'),
        const SizedBox(height: 14),
        kolomTeks(qty, 'Jumlah Masuk', angka: true),
        kolomTeks(note, 'Catatan', hint: 'Opsional, contoh: belanja pasar'),
        const SizedBox(height: 6),
      ],
      onSimpan: () async {
        final jumlah = int.tryParse(qty.text) ?? 0;
        if (jumlah < 1) return ('Isi jumlah masuk minimal 1.', false);
        return kirimData('POST', '/stock-in', {
          'product_id': m['id'],
          'quantity': jumlah,
          'note': note.text.trim(),
        });
      },
    );
    if (pesan != null && context.mounted) toastHasil(context, pesan, true);
  }

  @override
  Widget build(BuildContext context) => DaftarAdmin(
    paths: const ['/products'],
    kosong: 'Belum ada menu yang dilacak stoknya.',
    saring: (m) => m['track_stock'] == true, // hanya menu berstok
    kartu: (m, buka) {
      final menipis = (m['stock'] as int) <= (m['min_stock'] as int);
      return KartuBaris(
        depan: ikonBulat(Icons.inventory_2_outlined),
        judul: '${m['name']}',
        sub: 'Stok ${m['stock']} · minimum ${m['min_stock']}',
        lencana: menipis ? 'Menipis' : null,
        onTap: buka,
      );
    },
    onForm: (data, m) => _form(context, m!),
  );
}
