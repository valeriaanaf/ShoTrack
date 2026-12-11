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
