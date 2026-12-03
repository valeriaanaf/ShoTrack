import 'package:flutter/material.dart';

import 'core/api_client.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(home: TesKoneksi());
  }
}

/// Layar sementara: memastikan aplikasi bisa menghubungi API Laravel.
class TesKoneksi extends StatefulWidget {
  const TesKoneksi({super.key});

  @override
  State<TesKoneksi> createState() => _TesKoneksiState();
}

class _TesKoneksiState extends State<TesKoneksi> {
  String hasil = 'Belum dites';

  /// Memanggil POST /api/login dengan akun kasir contoh
  Future<void> tes() async {
    setState(() => hasil = 'Menghubungi server...');
    try {
      final res = await ApiClient.instance.dio.post(
        '/login',
        data: {'username': 'kasir', 'password': 'kasir123'},
      );
      setState(() => hasil = '${res.statusCode}: ${res.data['message']}');
    } catch (e) {
      setState(() => hasil = 'Gagal: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ShoTrack: tes koneksi')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(hasil, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: tes, child: const Text('Tes Koneksi')),
          ],
        ),
      ),
    );
  }
}
