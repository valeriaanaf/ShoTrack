import 'package:intl/intl.dart';

final _rp = NumberFormat.currency(
  locale: 'id',
  symbol: 'Rp ',
  decimalDigits: 0,
);

/// Memformat angka menjadi rupiah, contoh: 200000 -> "Rp 200.000"
String rupiah(num n) => _rp.format(n);

/// Mengambil angka dari teks isian, contoh: "200.000" -> 200000
double angka(String s) =>
    double.tryParse(s.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

const _bulan = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// Contoh: 24 Desember 2026
String tanggalPanjang(DateTime d) =>
    '${d.day} ${_bulan[d.month - 1]} ${d.year}';

/// Contoh: Desember 2026
String bulanTahun(DateTime d) => '${_bulan[d.month - 1]} ${d.year}';
