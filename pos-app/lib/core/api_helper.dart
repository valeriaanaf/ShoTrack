import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';

import 'api_client.dart';

/// Daftar baris data dari API.
typedef Daftar = List<Map<String, dynamic>>;

/// Mengirim data (POST/PUT/DELETE) ke API. Mengembalikan (pesan server, berhasil atau tidak).
Future<(String, bool)> kirimData(
  String method,
  String path,
  Map<String, dynamic> data,
) async {
  try {
    final res = await ApiClient.instance.dio.request(
      path,
      data: data,
      options: Options(method: method),
    );
    final ok = res.statusCode == 200 || res.statusCode == 201;
    return ('${res.data['message'] ?? (ok ? 'Berhasil.' : 'Gagal.')}', ok);
  } catch (_) {
    return ('Tidak bisa terhubung ke server.', false);
  }
}

/// Mengambil daftar (GET) dari API. Mengembalikan (data, pesan error).
Future<(Daftar?, String?)> ambilDaftar(String path) async {
  try {
    final res = await ApiClient.instance.dio.get(path);
    if (res.statusCode == 200) {
      return (Daftar.from(res.data), null);
    }
    return (null, '${res.data['message'] ?? 'Gagal memuat data.'}');
  } catch (_) {
    return (null, 'Tidak bisa terhubung ke server.');
  }
}

/// Seperti kirimData, tapi juga mengembalikan id data baru (data['id']).
/// Dipakai saat menu baru dibuat, karena id dibutuhkan untuk unggah gambar.
Future<(String, bool, int?)> kirimDataId(
  String method,
  String path,
  Map<String, dynamic> data,
) async {
  try {
    final res = await ApiClient.instance.dio.request(
      path,
      data: data,
      options: Options(method: method),
    );
    final ok = res.statusCode == 200 || res.statusCode == 201;
    final id = res.data['data']?['id']; // id baris yang baru dibuat
    return (
      '${res.data['message'] ?? (ok ? 'Berhasil.' : 'Gagal.')}',
      ok,
      id is int ? id : null,
    );
  } catch (_) {
    return ('Tidak bisa terhubung ke server.', false, null);
  }
}

/// Memilih gambar (png/jpg) dari perangkat. Mengembalikan (file, pesan error).
/// (null, null) = dibatalkan. Dibaca sebagai bytes agar jalan di Chrome juga.
Future<(PlatformFile?, String?)> pilihGambar() async {
  final r = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: ['png', 'jpg', 'jpeg'],
    withData: true, // isi file dibaca ke memori (tanpa path)
  );
  if (r == null) return (null, null); // pengguna membatalkan
  final f = r.files.single;
  if (f.bytes == null) return (null, 'File tidak bisa dibaca.');
  if (f.size > 2 * 1024 * 1024) return (null, 'Ukuran gambar maksimal 2 MB.');
  return (f, null);
}

/// Mengunggah file (multipart POST). field = nama kolom form di server.
Future<(String, bool)> kirimFile(
  String path,
  String field,
  PlatformFile f,
) async {
  try {
    final jenis = f.extension?.toLowerCase() == 'png' ? 'png' : 'jpeg';
    final form = FormData.fromMap({
      field: MultipartFile.fromBytes(
        f.bytes!,
        filename: f.name,
        contentType: DioMediaType.parse('image/$jenis'),
      ),
    });
    final res = await ApiClient.instance.dio.post(path, data: form);
    final ok = res.statusCode == 200 || res.statusCode == 201;
    return ('${res.data['message'] ?? (ok ? 'Berhasil.' : 'Gagal.')}', ok);
  } catch (_) {
    return ('Tidak bisa terhubung ke server.', false);
  }
}
