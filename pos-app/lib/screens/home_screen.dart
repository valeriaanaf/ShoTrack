import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';

// Halaman utama sementara: menampilkan pengguna yang login dan tombol keluar.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context
        .watch<
          AuthProvider
        >(); // watch = layar ikut diperbarui saat auth berubah
    return Scaffold(
      appBar: AppBar(title: const Text('ShoTrack')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Halo, ${auth.user?['name']}',
              style: const TextStyle(fontSize: 22),
            ),
            Text('Role: ${auth.user?['role']}'),
            const SizedBox(height: 20),
            OutlinedButton(onPressed: auth.logout, child: const Text('Keluar')),
          ],
        ),
      ),
    );
  }
}
