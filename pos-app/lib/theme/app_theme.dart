import 'package:material_ui/material_ui.dart';

/// Warna utama ShoTrack (dari desain Stitch)
class AppColors {
  static const navy = Color(0xFF1B4353); // kartu hero
  static const amber = Color(0xFFF5A641); // tombol utama
  static const onAmber = Color(0xFF122B36);
  static const peach = Color(0xFFFDEEE1); // kartu sekunder
  static const bg = Color(0xFFF8F9FA); // latar layar
  static const field = Color(0xFFEEF1F4); // latar input
  static const text = Color(0xFF162B35);
  static const textSoft = Color(0xFF5C6B73);
  static const line = Color(0xFFE3E8EC);
  static const error = Color(0xFFC62828);
  static const errorBg = Color(0xFFFDECEA);
  static const orange = Color(0xFFD97706); // kata aksen di judul
}

/// Gaya teks dasar; JetBrainsMono dipakai untuk nomor struk
class AppText {
  static const mono = TextStyle(fontFamily: 'JetBrainsMono', fontSize: 13);
  static const title = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontWeight: FontWeight.w700,
    color: AppColors.text,
  );
}

/// Tema global aplikasi (tanpa night mode)
class AppTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.navy,
      primary: AppColors.navy,
      secondary: AppColors.amber,
      surface: Colors.white,
      error: AppColors.error,
    );
    // Font isi Inter; judul memakai AppText.title (Plus Jakarta Sans)
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: 'Inter',
      colorScheme: scheme,
    );
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.bg,
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.text,
        displayColor: AppColors.text,
      ),
      // Judul halaman gaya iOS: rata tengah, tanpa bayangan
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.bg,
        foregroundColor: AppColors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: AppColors.text,
        ),
      ),
      // Tombol utama: amber, bentuk pil
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.amber,
          foregroundColor: AppColors.onAmber,
          minimumSize: const Size.fromHeight(50),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
      // Kolom input: abu muda tanpa garis, garis navy saat fokus
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.field,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.navy),
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
    );
  }
}
