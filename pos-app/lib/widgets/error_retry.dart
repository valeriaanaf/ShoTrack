import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Tampilan saat gagal memuat data dari server: ikon, pesan, tombol "Coba lagi".
class ErrorRetry extends StatelessWidget {
  final String pesan;
  final VoidCallback onRetry;
  const ErrorRetry({super.key, required this.pesan, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: AppColors.errorBg,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.wifi_off_rounded, color: AppColors.error),
          ),
          const SizedBox(height: 14),
          Text(
            pesan,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSoft),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: onRetry,
            // wajib: tema memakai lebar penuh
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.refresh, size: 18),
                SizedBox(width: 8),
                Text('Coba lagi'),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}