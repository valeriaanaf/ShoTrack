import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../core/api_client.dart';
import '../core/format.dart';
import 'receipt_screen.dart';

/// Layar Riwayat Penjualan (rancangan: Gambar 3.13, form kedua).
/// Kasir melihat transaksinya sendiri, admin melihat semua (diatur oleh server).
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  DateTime _tanggal = DateTime.now();
  List<Map<String, dynamic>> _data = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  /// Memuat transaksi pada tanggal terpilih (GET /transactions?date=yyyy-MM-dd).
  Future<void> _muat() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiClient.instance.dio.get(
        '/transactions',
        queryParameters: {'date': DateFormat('yyyy-MM-dd').format(_tanggal)},
      );
      if (res.statusCode == 200) {
        _data = List<Map<String, dynamic>>.from(res.data);
      } else {
        _error = res.data['message']?.toString() ?? 'Gagal memuat riwayat.';
      }
    } catch (_) {
      _error = 'Tidak bisa terhubung ke server.';
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

  /// Membuka kalender untuk memilih tanggal.
  Future<void> _pilihTanggal() async {
    final dipilih = await showDatePicker(
      context: context,
      initialDate: _tanggal,
      firstDate: DateTime(2026),
      lastDate: DateTime.now(),
    );
    if (dipilih == null) return;
    _tanggal = dipilih;
    _muat();
  }

  /// Mengambil detail transaksi lalu menampilkannya sebagai struk virtual.
  Future<void> _lihatStruk(int id) async {
    try {
      final res = await ApiClient.instance.dio.get('/transactions/$id');
      if (!mounted) return;
      if (res.statusCode == 200) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                ReceiptScreen(data: Map<String, dynamic>.from(res.data)),
          ),
        );
      } else {
        _pesan(res.data['message']?.toString() ?? 'Gagal membuka struk.');
      }
    } catch (_) {
      _pesan('Tidak bisa terhubung ke server.');
    }
  }

  void _pesan(String teks) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));

  @override
  Widget build(BuildContext context) {
    // Total penjualan pada hari terpilih
    final total = _data.fold<double>(
      0,
      (s, t) => s + (double.tryParse('${t['total']}') ?? 0),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Penjualan')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pilihTanggal,
                        icon: const Icon(Icons.calendar_today, size: 18),
                        label: Text(DateFormat('dd/MM/yyyy').format(_tanggal)),
                      ),
                    ),
                    IconButton(
                      onPressed: _muat,
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
              ),
              if (!_loading && _error == null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${_data.length} transaksi'),
                      Text(
                        rupiah(total),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? Center(child: Text(_error!))
                    : _data.isEmpty
                    ? const Center(
                        child: Text('Belum ada transaksi pada tanggal ini.'),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _data.length,
                        itemBuilder: (_, i) => _kartu(_data[i]),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Satu kartu transaksi: nomor struk, rincian singkat, total, dan tombol Lihat Struk.
  Widget _kartu(Map<String, dynamic> t) {
    final jam = DateFormat('HH:mm')
        .format(DateTime.parse(t['created_at']).toLocal());
    final jenis = t['order_type'] == 'dine_in'
        ? 'Dine In${t['table_no'] != null ? ' / Meja ${t['table_no']}' : ''}'
        : 'Takeaway';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${t['invoice_no']}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    '$jam · $jenis · ${t['user']?['name'] ?? ''}',
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  rupiah(double.tryParse('${t['total']}') ?? 0),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                TextButton(
                  onPressed: () => _lihatStruk(t['id']),
                  child: const Text('Lihat Struk'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
