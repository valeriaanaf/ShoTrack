# ShoTrack

Aplikasi Point of Sale (POS) coffee shop berbasis mobile: kasir mencatat pesanan,
diskon, pajak, dan shift, sedangkan admin mengelola menu, stok, dan laporan penjualan.

**Teknologi:** Laravel 13, PostgreSQL, Laravel Sanctum (backend REST API), Flutter (aplikasi kasir).

**Fitur:** login admin dan kasir, kelola menu dan stok, transaksi dengan diskon dan pajak,
shift kasir dengan selisih kas, struk virtual, riwayat penjualan, laporan harian dan bulanan.

## Instalasi Backend

1. Pasang PHP 8.3+, Composer, dan PostgreSQL. Aktifkan ekstensi `pdo_pgsql`.
2. Buat database kosong bernama `db_pos_coffeeshop`.
3. Di folder `pos-backend`:
   - `composer install`
   - salin `.env.example` menjadi `.env`, isi `DB_PASSWORD`
   - `php artisan key:generate`
   - `php artisan migrate:fresh --seed`
   - `php artisan serve`

## Akun Contoh

- Admin: `admin` / `admin123`
- Kasir: `kasir` / `kasir123`
