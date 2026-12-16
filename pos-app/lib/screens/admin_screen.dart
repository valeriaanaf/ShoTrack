import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/api_client.dart';
import '../core/api_helper.dart';
import '../core/format.dart';

/// Layar admin: kelola menu, diskon, stok masuk, dan pengaturan outlet (rancangan: Gambar 3.9 dan 3.10).
class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Kelola Data'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Menu'),
              Tab(text: 'Diskon'),
              Tab(text: 'Stok Masuk'),
              Tab(text: 'Outlet'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [_MenuTab(), _DiscountTab(), _StockTab(), _SettingTab()],
        ),
      ),
    );
  }
}

/// Menampilkan pesan singkat di bawah layar.
void _info(BuildContext c, String pesan) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(pesan)));

// ───────────────────────── Tab Menu ─────────────────────────
class _MenuTab extends StatefulWidget {
  const _MenuTab();
  @override
  State<_MenuTab> createState() => _MenuTabState();
}

class _MenuTabState extends State<_MenuTab> {
  List<Map<String, dynamic>> _menu = [], _kat = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  /// Memuat menu (admin melihat semua, termasuk nonaktif) dan kategori.
  Future<void> _muat() async {
    setState(() => _loading = true);
    try {
      final dio = ApiClient.instance.dio;
      final r = await Future.wait([
        dio.get('/products'),
        dio.get('/categories'),
      ]);
      _menu = List<Map<String, dynamic>>.from(r[0].data);
      _kat = List<Map<String, dynamic>>.from(r[1].data);
    } catch (_) {}
    if (!mounted) return;
    setState(() => _loading = false);
  }

  /// Dialog tambah (m == null) atau ubah menu.
  Future<void> _form([Map<String, dynamic>? m]) async {
    final code = TextEditingController(text: '${m?['code'] ?? ''}');
    final name = TextEditingController(text: '${m?['name'] ?? ''}');
    final price = TextEditingController(
      text: m == null ? '' : double.parse('${m['price']}').toStringAsFixed(0),
    );
    final stock = TextEditingController(text: '${m?['stock'] ?? 0}');
    final minStock = TextEditingController(text: '${m?['min_stock'] ?? 0}');
    int? kat = m?['category_id'] ?? (_kat.isNotEmpty ? _kat.first['id'] : null);
    bool track = m?['track_stock'] ?? false;
    bool aktif = m?['is_active'] ?? true;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(m == null ? 'Tambah Menu' : 'Ubah Menu'),
          content: SizedBox(
            width: 380,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: code,
                    decoration: const InputDecoration(labelText: 'Kode Menu'),
                  ),
                  TextField(
                    controller: name,
                    decoration: const InputDecoration(labelText: 'Nama Menu'),
                  ),
                  DropdownButtonFormField<int>(
                    initialValue: kat,
                    decoration: const InputDecoration(labelText: 'Kategori'),
                    items: _kat
                        .map(
                          (k) => DropdownMenuItem<int>(
                            value: k['id'] as int,
                            child: Text('${k['name']}'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setS(() => kat = v),
                  ),
                  TextField(
                    controller: price,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Harga',
                      prefixText: 'Rp ',
                    ),
                  ),
                  SwitchListTile(
                    title: const Text('Lacak Stok'),
                    value: track,
                    onChanged: (v) => setS(() => track = v),
                  ),
                  if (track)
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: stock,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Stok',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: minStock,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Stok Minimum',
                            ),
                          ),
                        ),
                      ],
                    ),
                  SwitchListTile(
                    title: const Text('Status Aktif'),
                    value: aktif,
                    onChanged: (v) => setS(() => aktif = v),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () async {
                final (pesan, ok) = await kirimData(
                  m == null ? 'POST' : 'PUT',
                  m == null ? '/products' : '/products/${m['id']}',
                  {
                    'category_id': kat,
                    'code': code.text.trim(),
                    'name': name.text.trim(),
                    'price': angka(price.text),
                    'track_stock': track,
                    'stock': track
                        ? (int.tryParse(stock.text) ?? 0)
                        : 0, // menu tanpa stok dikirim 0
                    'min_stock': track ? (int.tryParse(minStock.text) ?? 0) : 0,
                    'is_active': aktif,
                  },
                );
                if (!mounted || !ctx.mounted) return;
                _info(context, pesan);
                if (ok) {
                  Navigator.pop(ctx);
                  _muat();
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _form(),
        child: const Icon(Icons.add),
      ),
      body: ListView(
        children: [
          for (final m in _menu)
            ListTile(
              title: Text(
                '${m['name']}${m['is_active'] == true ? '' : ' (nonaktif)'}',
              ),
              subtitle: Text(
                '${m['code']} · ${rupiah(double.parse('${m['price']}'))}${m['track_stock'] == true ? ' · stok ${m['stock']}' : ''}',
              ),
              trailing: const Icon(Icons.edit, size: 18),
              onTap: () => _form(m),
            ),
        ],
      ),
    );
  }
}

// ───────────────────────── Tab Diskon ─────────────────────────
class _DiscountTab extends StatefulWidget {
  const _DiscountTab();
  @override
  State<_DiscountTab> createState() => _DiscountTabState();
}

class _DiscountTabState extends State<_DiscountTab> {
  List<Map<String, dynamic>> _data = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() => _loading = true);
    try {
      final r = await ApiClient.instance.dio.get('/discounts');
      _data = List<Map<String, dynamic>>.from(r.data);
    } catch (_) {}
    if (!mounted) return;
    setState(() => _loading = false);
  }

  /// Dialog tambah (m == null) atau ubah diskon.
  Future<void> _form([Map<String, dynamic>? m]) async {
    final name = TextEditingController(text: '${m?['name'] ?? ''}');
    final value = TextEditingController(
      text: m == null ? '' : double.parse('${m['value']}').toStringAsFixed(0),
    );
    String type = m?['type'] ?? 'persen';
    bool aktif = m?['is_active'] ?? true;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(m == null ? 'Tambah Diskon' : 'Ubah Diskon'),
          content: SizedBox(
            width: 380,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: name,
                    decoration: const InputDecoration(labelText: 'Nama Diskon'),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: type,
                    decoration: const InputDecoration(
                      labelText: 'Jenis Diskon',
                    ),
                    items: const [
                      DropdownMenuItem(value: 'persen', child: Text('Persen')),
                      DropdownMenuItem(
                        value: 'nominal',
                        child: Text('Nominal'),
                      ),
                    ],
                    onChanged: (v) => setS(() => type = v!),
                  ),
                  TextField(
                    controller: value,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: 'Nilai Diskon',
                      suffixText: type == 'persen' ? '%' : 'Rp',
                    ),
                  ),
                  SwitchListTile(
                    title: const Text('Status Aktif'),
                    value: aktif,
                    onChanged: (v) => setS(() => aktif = v),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () async {
                final (pesan, ok) = await kirimData(
                  m == null ? 'POST' : 'PUT',
                  m == null ? '/discounts' : '/discounts/${m['id']}',
                  {
                    'name': name.text.trim(),
                    'type': type,
                    'value': angka(value.text),
                    'is_active': aktif,
                  },
                );
                if (!mounted || !ctx.mounted) return;
                _info(context, pesan);
                if (ok) {
                  Navigator.pop(ctx);
                  _muat();
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _form(),
        child: const Icon(Icons.add),
      ),
      body: ListView(
        children: [
          for (final m in _data)
            ListTile(
              title: Text(
                '${m['name']}${m['is_active'] == true ? '' : ' (nonaktif)'}',
              ),
              subtitle: Text(
                m['type'] == 'persen'
                    ? '${double.parse('${m['value']}').toStringAsFixed(0)}%'
                    : rupiah(double.parse('${m['value']}')),
              ),
              trailing: const Icon(Icons.edit, size: 18),
              onTap: () => _form(m),
            ),
        ],
      ),
    );
  }
}

// ───────────────────────── Tab Stok Masuk ─────────────────────────
class _StockTab extends StatefulWidget {
  const _StockTab();
  @override
  State<_StockTab> createState() => _StockTabState();
}

class _StockTabState extends State<_StockTab> {
  List<Map<String, dynamic>> _menu = [];
  int? _id;
  final _qty = TextEditingController();
  final _note = TextEditingController();
  bool _loading = true, _kirim = false;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  /// Memuat menu yang dilacak stoknya saja.
  Future<void> _muat() async {
    try {
      final r = await ApiClient.instance.dio.get('/products');
      _menu = List<Map<String, dynamic>>.from(r.data)
          .where((m) => m['track_stock'] == true)
          .toList();
    } catch (_) {}
    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _simpan() async {
    final jumlah = int.tryParse(_qty.text) ?? 0;
    if (_id == null || jumlah < 1) {
      _info(context, 'Pilih menu dan isi jumlah masuk.');
      return;
    }
    setState(() => _kirim = true);
    final (pesan, ok) = await kirimData('POST', '/stock-in', {
      'product_id': _id,
      'quantity': jumlah,
      'note': _note.text.trim(),
    });
    if (!mounted) return;
    setState(() => _kirim = false);
    _info(context, pesan);
    if (ok) {
      _qty.clear();
      _note.clear();
      _muat(); // segarkan angka stok di daftar
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        DropdownButtonFormField<int>(
          initialValue: _id,
          decoration: const InputDecoration(
            labelText: 'Pilih Menu',
            border: OutlineInputBorder(),
          ),
          items: _menu
              .map(
                (m) => DropdownMenuItem<int>(
                  value: m['id'] as int,
                  child: Text('${m['name']} (stok ${m['stock']})'),
                ),
              )
              .toList(),
          onChanged: (v) => setState(() => _id = v),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _qty,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(
            labelText: 'Jumlah Masuk',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _note,
          decoration: const InputDecoration(
            labelText: 'Catatan',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _kirim ? null : _simpan,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: const StadiumBorder(),
          ),
          child: const Text('Simpan Stok'),
        ),
      ],
    );
  }
}

// ───────────────────────── Tab Outlet ─────────────────────────
class _SettingTab extends StatefulWidget {
  const _SettingTab();
  @override
  State<_SettingTab> createState() => _SettingTabState();
}

class _SettingTabState extends State<_SettingTab> {
  final _c = {
    for (final k in [
      'store_name',
      'address',
      'phone',
      'wifi_name',
      'wifi_password',
      'tax_percent',
      'receipt_footer',
    ])
      k: TextEditingController(),
  };
  bool _loading = true, _kirim = false;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  /// Mengisi kolom dari pengaturan yang tersimpan (GET /settings).
  Future<void> _muat() async {
    try {
      final r = await ApiClient.instance.dio.get('/settings');
      final s = Map<String, dynamic>.from(r.data);
      for (final k in _c.keys) {
        _c[k]!.text = '${s[k] ?? ''}';
      }
      final t = double.tryParse('${s['tax_percent']}'); // "10.00" -> "10"
      _c['tax_percent']!.text = t == null
          ? ''
          : (t % 1 == 0 ? t.toStringAsFixed(0) : '$t');
    } catch (_) {}
    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _simpan() async {
    setState(() => _kirim = true);
    final data = {for (final e in _c.entries) e.key: e.value.text.trim()};
    // tax_percent kosong = tanpa pajak (null di database)
    final (pesan, ok) = await kirimData('PUT', '/settings', {
      ...data,
      'tax_percent': data['tax_percent']!.isEmpty
          ? null
          : double.tryParse(data['tax_percent']!),
    });
    if (!mounted) return;
    setState(() => _kirim = false);
    _info(context, ok ? pesan : 'Gagal: $pesan');
  }

  Widget _f(String key, String label, {bool angka = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextField(
      controller: _c[key],
      keyboardType: angka ? TextInputType.number : null,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _f('store_name', 'Nama Outlet'),
        _f('address', 'Alamat'),
        _f('phone', 'Telepon'),
        _f('wifi_name', 'Nama Wi-Fi'),
        _f('wifi_password', 'Password Wi-Fi'),
        _f('tax_percent', 'Persentase Pajak (%)', angka: true),
        _f('receipt_footer', 'Kalimat Penutup Struk'),
        FilledButton(
          onPressed: _kirim ? null : _simpan,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: const StadiumBorder(),
          ),
          child: const Text('Simpan Pengaturan'),
        ),
      ],
    );
  }
}
