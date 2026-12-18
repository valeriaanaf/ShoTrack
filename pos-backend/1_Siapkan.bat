@echo off
cd /d "%~dp0"
echo === Menyiapkan ShoTrack backend ===
if not exist vendor call composer install --no-interaction
if not exist .env (
  copy .env.example .env
  call php artisan key:generate
)
echo === Membuat tabel dan mengisi data contoh ===
call php artisan migrate:fresh --seed --force
echo Selesai. Jalankan 2_Jalankan.bat
pause