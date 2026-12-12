import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/shift_provider.dart';

/// Layar Buka Shift (rancangan: Gambar 3.8, form kedua).
class OpenShiftScreen extends StatefulWidget {
  const OpenShiftScreen({super.key});

  @override
  State<OpenShiftScreen> createState() => _OpenShiftScreenState();
}

class _OpenShiftScreenState extends State<OpenShiftScreen> {
  final _kasAwal = TextEditingController();
  bool _loading = false;
  String? _error;

  /// Dijalankan saat tombol Buka Shift ditekan.
  Future<void> _buka() async {
    if (_kasAwal.text.isEmpty) {
      setState(() => _error = 'Kas awal wajib diisi.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    final pesan = await context.read<ShiftProvider>().open(
      double.parse(_kasAwal.text),
    );
    if (!mounted) return;
    if (pesan != null) {
      setState(() {
        _loading = false;
        _error = pesan;
      });
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Shift berhasil dibuka.')));
    Navigator.pop(context); // kembali ke menu utama
  }

  @override
  Widget build(BuildContext context) {
    final nama = context.watch<AuthProvider>().user?['name'] ?? '';
    final sekarang = DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now());
    return Scaffold(
      appBar: AppBar(title: const Text('Buka Shift')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(24),
            children: [
              TextFormField(
                initialValue: nama,
                enabled: false, // hanya tampilan, tidak bisa diubah
                decoration: const InputDecoration(
                  labelText: 'Kasir',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                initialValue: sekarang,
                enabled: false,
                decoration: const InputDecoration(
                  labelText: 'Tanggal dan Jam',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _kasAwal,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                ], // hanya boleh angka
                decoration: const InputDecoration(
                  labelText: 'Kas Awal',
                  prefixText: 'Rp ',
                  border: OutlineInputBorder(),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: Colors.red)),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _loading ? null : _buka,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: const StadiumBorder(),
                ),
                child: _loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Buka Shift'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
