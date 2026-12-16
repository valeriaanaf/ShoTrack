import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../providers/auth_provider.dart';
import '../providers/shift_provider.dart';
import 'close_shift_screen.dart';
import 'open_shift_screen.dart';
import 'transaction_screen.dart';
import 'history_screen.dart';
import 'report_screen.dart';
import 'admin_screen.dart';

/// Menu utama. Kasir melihat status shift dan tombol Buka atau Tutup Shift.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // Muat status shift setelah layar pertama selesai dibangun
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<ShiftProvider>().load(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final shift = context.watch<ShiftProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('ShoTrack'),
        actions: [
          TextButton(onPressed: auth.logout, child: const Text('Keluar')),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: shift.loading
              ? const CircularProgressIndicator()
              : ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(24),
                  children: [
                    Text(
                      'Halo, ${auth.user?['name']}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text('Peran: ${auth.user?['role']}'),
                    const SizedBox(height: 20),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: shift.aktif
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Shift aktif',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    'Sejak ${DateFormat('dd/MM/yyyy HH:mm').format(shift.openedAt!)}',
                                  ),
                                  Text('Kas awal ${rupiah(shift.openingCash)}'),
                                ],
                              )
                            : const Text('Belum ada shift yang dibuka.'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => shift.aktif
                              ? const CloseShiftScreen()
                              : const OpenShiftScreen(),
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: const StadiumBorder(),
                      ),
                      child: Text(shift.aktif ? 'Tutup Shift' : 'Buka Shift'),
                    ),
                    const SizedBox(height: 5),
                    FilledButton.tonal(
                      // Transaksi hanya boleh kalau shift sudah dibuka
                      onPressed: shift.aktif
                          ? () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const TransactionScreen(),
                              ),
                            )
                          : null,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: const StadiumBorder(),
                      ),
                      child: const Text('Transaksi'),
                    ),
                    const SizedBox(height: 12),
                    // Riwayat: boleh dilihat admin dan Kasir
                    OutlinedButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const HistoryScreen(),
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: const StadiumBorder(),
                      ),
                      child: const Text('Riwayat Penjualan'),
                    ),
                    // Laporan: hanya tampil untuk admin
                    if (auth.isAdmin) ...[
                      // ───────────────────────── Laporan Penjualan ─────────────────────────
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ReportScreen(),
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: const StadiumBorder(),
                        ),
                        child: const Text('Laporan Penjualan'),
                      ),
                      // ───────────────────────── Kelola Data ─────────────────────────
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AdminScreen(),
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: const StadiumBorder(),
                        ),
                        child: const Text('Kelola Data'),
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}
