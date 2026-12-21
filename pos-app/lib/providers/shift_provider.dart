import 'package:flutter/foundation.dart';

import '../core/api_client.dart';

/// Menyimpan status shift kasir yang sedang login.
class ShiftProvider extends ChangeNotifier {
  Map<String, dynamic>? shift; // shift aktif, null = belum membuka shift
  double cashSales = 0; // penjualan tunai selama shift (masuk laci)
  double qrisSales = 0; // penjualan QRIS selama shift (tidak masuk laci)
  double expectedCash = 0; // kas seharusnya = kas awal + penjualan tunai
  bool loading = false;
  Map<String, dynamic>? hasilTutup; // hasil penutupan terakhir (pesan, selisih)

  bool get aktif => shift != null;
  double get openingCash => double.tryParse('${shift?['opening_cash']}') ?? 0;
  DateTime? get openedAt => shift == null
      ? null
      : DateTime.tryParse('${shift!['opened_at']}')?.toLocal();

  /// Mengambil status shift dari server (GET /shifts/current).
  Future<void> load() async {
    loading = true;
    notifyListeners();
    try {
      final res = await ApiClient.instance.dio.get('/shifts/current');
      if (res.statusCode == 200 && res.data['shift'] != null) {
        shift = Map<String, dynamic>.from(res.data['shift']);
        cashSales = (res.data['cash_sales'] as num).toDouble();
        qrisSales = (res.data['qris_sales'] as num).toDouble();
        expectedCash = (res.data['expected_cash'] as num).toDouble();
      } else {
        shift = null;
        cashSales = 0;
        qrisSales = 0;
        expectedCash = 0;
      }
    } catch (_) {
      shift = null;
    }
    loading = false;
    notifyListeners();
  }

  /// Membuka shift. Mengembalikan null kalau berhasil, atau pesan error.
  Future<String?> open(double kasAwal) async {
    try {
      final res = await ApiClient.instance.dio.post(
        '/shifts/open',
        data: {'opening_cash': kasAwal},
      );
      if (res.statusCode != 201) {
        return res.data['message']?.toString() ?? 'Gagal membuka shift.';
      }
      await load();
      return null;
    } catch (_) {
      return 'Tidak bisa terhubung ke server.';
    }
  }

  /// Menutup shift. Mengembalikan null kalau berhasil, atau pesan error.
  Future<String?> close(double kasAkhir, [String? catatan]) async {
    try {
      final res = await ApiClient.instance.dio.post(
        '/shifts/close',
        data: {
          'closing_cash': kasAkhir,
          // catatan opsional: dikirim hanya kalau diisi
          if (catatan != null && catatan.trim().isNotEmpty)
            'note': catatan.trim(),
        },
      );
      if (res.statusCode != 200) {
        return res.data['message']?.toString() ?? 'Gagal menutup shift.';
      }
      hasilTutup = {
        'message': res.data['message'],
        'selisih': (res.data['data']['difference'] as num).toDouble(),
      };
      await load(); // setelah ditutup, status kembali "belum ada shift"
      return null;
    } catch (_) {
      return 'Tidak bisa terhubung ke server.';
    }
  }
}
