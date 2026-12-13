import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../core/api_client.dart';
import '../core/format.dart';

/// Layar Laporan Penjualan, khusus admin (rancangan: Gambar 3.14).
class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  String _periode = 'daily'; // daily | monthly
  DateTime _tanggal = DateTime.now();
  Map<String, dynamic>? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  /// Memuat laporan (GET /reports/sales?period=...&date=...).
  Future<void> _muat() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ApiClient.instance.dio.get(
        '/reports/sales',
        queryParameters: {
          'period': _periode,
          'date': DateFormat('yyyy-MM-dd').format(_tanggal),
        },
      );
      if (res.statusCode == 200) {
        _data = Map<String, dynamic>.from(res.data);
      } else {
        _error = res.data['message']?.toString() ?? 'Gagal memuat laporan.';
      }
    } catch (_) {
      _error = 'Tidak bisa terhubung ke server.';
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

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

  @override
  Widget build(BuildContext context) {
    // Harian menampilkan tanggal lengkap, bulanan menampilkan bulan dan tahun
    final label = DateFormat(_periode == 'daily' ? 'dd/MM/yyyy' : 'MM/yyyy')
        .format(_tanggal);
    return Scaffold(
      appBar: AppBar(title: const Text('Laporan Penjualan')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'daily', label: Text('Harian')),
                  ButtonSegment(value: 'monthly', label: Text('Bulanan')),
                ],
                selected: {_periode},
                onSelectionChanged: (s) {
                  _periode = s.first;
                  _muat();
                },
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _pilihTanggal,
                icon: const Icon(Icons.calendar_today, size: 18),
                label: Text(label),
              ),
              const SizedBox(height: 16),
              if (_loading)
                const Center(child: CircularProgressIndicator())
              else if (_error != null)
                Center(child: Text(_error!))
              else if (_data != null)
                ..._isi(_data!),
            ],
          ),
        ),
      ),
    );
  }

  /// Ringkasan empat angka dan rincian transaksi.
  List<Widget> _isi(Map<String, dynamic> d) {
    final transaksi = List<Map<String, dynamic>>.from(d['transactions']);
    return [
      GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2,
        childAspectRatio: 2.2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        children: [
          _stat('Total Penjualan', rupiah(d['total_sales'] as num)),
          _stat('Jumlah Transaksi', '${d['transaction_count']}'),
          _stat('Total Diskon', rupiah(d['total_discount'] as num)),
          _stat('Total Pajak', rupiah(d['total_tax'] as num)),
        ],
      ),
      const SizedBox(height: 16),
      const Text(
        'Rincian Transaksi',
        style: TextStyle(fontWeight: FontWeight.w600),
      ),
      const SizedBox(height: 8),
      if (transaksi.isEmpty)
        const Text('Belum ada transaksi pada periode ini.'),
      for (final t in transaksi)
        Card(
          child: ListTile(
            title: Text(
              '${t['invoice_no']}',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              '${DateFormat('dd/MM HH:mm').format(DateTime.parse(t['created_at']).toLocal())} · '
              '${t['order_type'] == 'dine_in' ? 'Dine In' : 'Takeaway'}',
            ),
            trailing: Text(
              rupiah(double.tryParse('${t['total']}') ?? 0),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
    ];
  }

  Widget _stat(String judul, String nilai) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            judul,
            style: const TextStyle(fontSize: 11, color: Colors.black54),
          ),
          Text(
            nilai,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    ),
  );
}
