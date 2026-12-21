import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import '../theme/motion.dart';

/// Layar login admin dan kasir (desain Stitch: hero navy + kartu putih).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _sembunyi = true;
  MorphState _state = MorphState.diam; // diam, proses, sukses
  String? _error;

  /// Dijalankan saat tombol Masuk ditekan: spinner, lalu centang, lalu pindah layar.
  Future<void> _masuk() async {
    if (_state != MorphState.diam) return; // abaikan tekan ganda
    if (_username.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'Username dan password wajib diisi.');
      return;
    }
    setState(() {
      _state = MorphState.proses;
      _error = null;
    });
    final pesan = await context.read<AuthProvider>().login(
      _username.text.trim(),
      _password.text,
      tahan: true, // layar belum pindah, tunggu animasi sukses
    );
    if (!mounted) return;
    if (pesan != null) {
      setState(() {
        _state = MorphState.diam;
        _error = pesan;
      });
      return;
    }
    setState(() => _state = MorphState.sukses); // tombol jadi centang hijau
    await Future.delayed(const Duration(milliseconds: 800)); // centang terbaca
    if (!mounted) return;
    context.read<AuthProvider>().lanjutMasuk();
  }

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  /// Label kecil di atas kolom input.
  Widget _label(String teks) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      teks,
      style: const TextStyle(fontSize: 12, color: AppColors.textSoft),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(20),
              children: [
                // Judul dua warna + ikon kafe
                Reveal(
                  index: 0,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text.rich(
                              TextSpan(
                                style: AppText.title.copyWith(fontSize: 28),
                                children: const [
                                  TextSpan(
                                    text: 'ShoTrack ',
                                    style: TextStyle(color: AppColors.orange),
                                  ),
                                  TextSpan(text: 'Point of Sale'),
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              '28 Coffee Yogyakarta',
                              style: TextStyle(color: AppColors.textSoft),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(
                          color: AppColors.peach,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.local_cafe_outlined,
                          color: AppColors.navy,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Kartu hero navy
                Reveal(
                  index: 1,
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.navy,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Status Sistem Outlet',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Siap Memulai Shift',
                                style: AppText.title.copyWith(
                                  color: Colors.white,
                                  fontSize: 18,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.amber,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: const Text(
                                  'Kasir & Admin',
                                  style: TextStyle(
                                    color: AppColors.onAmber,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Lingkaran inisial "ST" (muncul dengan pegas)
                        SpringIn(
                          delay: const Duration(milliseconds: 250),
                          child: Container(
                            width: 64,
                            height: 64,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.amber,
                                width: 4,
                              ),
                            ),
                            child: Text(
                              'ST',
                              style: AppText.title.copyWith(
                                color: Colors.white,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Kartu form login
                Reveal(
                  index: 2,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Masuk ke Akun',
                            style: AppText.title.copyWith(fontSize: 18),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Gunakan akun kasir atau admin untuk akses POS.',
                            style: TextStyle(color: AppColors.textSoft),
                          ),
                          const SizedBox(height: 20),
                          _label('Username'),
                          TextField(
                            controller: _username,
                            autofillHints: const [AutofillHints.username],
                            decoration: const InputDecoration(
                              hintText: 'Masukkan username',
                              prefixIcon: Icon(Icons.person_outline, size: 20),
                            ),
                          ),
                          const SizedBox(height: 14),
                          _label('Password'),
                          TextField(
                            controller: _password,
                            obscureText: _sembunyi,
                            onSubmitted: (_) => _masuk(), // Enter = masuk
                            decoration: InputDecoration(
                              hintText: 'Masukkan password',
                              prefixIcon: const Icon(
                                Icons.lock_outline,
                                size: 20,
                              ),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _sembunyi
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                  size: 20,
                                ),
                                onPressed: () =>
                                    setState(() => _sembunyi = !_sembunyi),
                              ),
                            ),
                          ),
                          // Pesan error: tumbuh halus (layout animation)
                          AnimatedSize(
                            duration: AppMotion.masuk,
                            curve: AppMotion.kurvaMasuk,
                            child: _error == null
                                ? const SizedBox(width: double.infinity)
                                : Padding(
                                    padding: const EdgeInsets.only(top: 14),
                                    child: Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: AppColors.errorBg,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        _error!,
                                        style: const TextStyle(
                                          color: AppColors.error,
                                        ),
                                      ),
                                    ),
                                  ),
                          ),
                          const SizedBox(height: 20),
                          MorphButton(
                            state: _state,
                            label: 'Masuk ke Kasir',
                            ikon: Icons.arrow_forward,
                            onPressed: _masuk,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
