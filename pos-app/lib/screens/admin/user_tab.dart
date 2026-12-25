import 'package:material_ui/material_ui.dart';

import '../../core/api_helper.dart';
import '../../widgets/admin_widgets.dart';

/// Tab Pengguna: tambah dan ubah akun admin/kasir (tidak ada hapus, nonaktifkan saja).
class UserTab extends StatelessWidget {
  const UserTab({super.key});

  /// Form tambah (u == null) atau ubah pengguna.
  Future<void> _form(BuildContext context, Map<String, dynamic>? u) async {
    final name = TextEditingController(text: '${u?['name'] ?? ''}');
    final username = TextEditingController(text: '${u?['username'] ?? ''}');
    final pass = TextEditingController();
    String role = u?['role'] ?? 'kasir';
    bool aktif = u?['is_active'] ?? true;

    final pesan = await tampilSheet(
      context,
      judul: u == null ? 'Tambah Pengguna' : 'Ubah Pengguna',
      isi: (setS) => [
        kolomTeks(name, 'Nama'),
        kolomTeks(username, 'Username'),
        kolomTeks(
          pass,
          'Password',
          sembunyi: true,
          hint: u == null ? 'Minimal 6 karakter' : 'Kosongkan jika tidak diganti',
        ),
        labelKolom('Peran'),
        DropdownButtonFormField<String>(
          initialValue: role,
          isExpanded: true,
          items: const [
            DropdownMenuItem(value: 'kasir', child: Text('Kasir')),
            DropdownMenuItem(value: 'admin', child: Text('Admin')),
          ],
          onChanged: (v) => setS(() => role = v!),
        ),
        const SizedBox(height: 14),
        // Akun baru selalu aktif; saklar hanya muncul saat mengubah
        if (u != null)
          barisSwitch('Status Aktif', aktif, (v) => setS(() => aktif = v)),
        const SizedBox(height: 12),
      ],
      onSimpan: () async {
        if (u == null && pass.text.length < 6) {
          return ('Password minimal 6 karakter.', false);
        }
        return kirimData(
          u == null ? 'POST' : 'PUT',
          u == null ? '/users' : '/users/${u['id']}',
          {
            'name': name.text.trim(),
            'username': username.text.trim(),
            'role': role,
            'is_active': aktif,
            // password kosong = tetap pakai yang lama
            if (pass.text.isNotEmpty) 'password': pass.text,
          },
        );
      },
    );
    if (pesan != null && context.mounted) toastHasil(context, pesan, true);
  }

  @override
  Widget build(BuildContext context) => DaftarAdmin(
    paths: const ['/users'],
    teksTambah: 'Tambah Pengguna',
    kosong: 'Belum ada pengguna.',
    kartu: (u, buka) => KartuBaris(
      depan: ikonBulat(
        u['role'] == 'admin'
            ? Icons.admin_panel_settings_outlined
            : Icons.person_outline,
      ),
      judul: '${u['name']}',
      sub: '@${u['username']} · ${u['role']}',
      lencana: u['is_active'] == true ? null : 'Nonaktif',
      onTap: buka,
    ),
    onForm: (data, u) => _form(context, u),
  );
}