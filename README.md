# Shot Track - POS Coffee Shop

Aplikasi Point of Sale coffee shop. Backend: Laravel + PostgreSQL. Aplikasi kasir: Flutter.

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
