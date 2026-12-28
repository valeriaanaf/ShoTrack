@echo off
rem ============================================================
rem ShoTrack - Persiapan (jalankan SEKALI): database + pengaturan server
rem ============================================================
setlocal
cd /d "%~dp0"
title ShoTrack - Persiapan
echo === ShoTrack: persiapan database dan server ===
echo.

rem --- 1. Cari psql (alat PostgreSQL) ---
set "PSQL="
where psql >nul 2>nul && set "PSQL=psql"
if not defined PSQL for /d %%D in ("C:\Program Files\PostgreSQL\*") do if exist "%%D\bin\psql.exe" set "PSQL=%%D\bin\psql.exe"
if not defined PSQL (
  echo [GAGAL] PostgreSQL belum terpasang. Pasang PostgreSQL 16 atau lebih baru, lalu jalankan ulang file ini.
  pause
  exit /b 1
)

rem --- 2. Cek PHP bawaan paket ---
set "PHP=%~dp0php\php.exe"
if not exist "%PHP%" (
  echo [GAGAL] Folder php tidak ditemukan. Ekstrak SELURUH isi zip, jangan hanya sebagian.
  pause
  exit /b 1
)

rem --- 3. Password user postgres milik komputer ini ---
echo Masukkan password user "postgres" (dibuat saat memasang PostgreSQL).
set /p PGPASSWORD=Password postgres: 
echo.
"%PSQL%" -U postgres -h 127.0.0.1 -tAc "SELECT 1" >nul 2>nul
if errorlevel 1 (
  echo [GAGAL] Tidak bisa terhubung ke PostgreSQL. Periksa password dan pastikan layanan PostgreSQL berjalan di port 5432.
  pause
  exit /b 1
)

rem --- 4. Buat user "shotrack" (atau perbarui kalau sudah ada) ---
"%PSQL%" -U postgres -h 127.0.0.1 -q -c "DO $$ BEGIN IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname='shotrack') THEN CREATE ROLE shotrack LOGIN PASSWORD 'shotrack123'; ELSE ALTER ROLE shotrack LOGIN PASSWORD 'shotrack123'; END IF; END $$;"

rem --- 5. Kalau database lama sudah ada: minta konfirmasi sebelum dihapus ---
set "ADA="
"%PSQL%" -U postgres -h 127.0.0.1 -tAc "SELECT 1 FROM pg_database WHERE datname='db_pos_coffeeshop'" > "%TEMP%\shotrack_db.txt"
set /p ADA=<"%TEMP%\shotrack_db.txt"
if defined ADA (
  echo Database db_pos_coffeeshop SUDAH ADA. Mengisi ulang akan MENGHAPUS semua datanya.
  choice /c YN /m "Lanjut dan hapus data lama"
  if errorlevel 2 (
    echo Dibatalkan.
    pause
    exit /b 0
  )
  "%PSQL%" -U postgres -h 127.0.0.1 -q -c "DROP DATABASE db_pos_coffeeshop WITH (FORCE);"
)

rem --- 6. Buat database lalu isi dari file dump ---
"%PSQL%" -U postgres -h 127.0.0.1 -q -c "CREATE DATABASE db_pos_coffeeshop OWNER shotrack TEMPLATE template0 ENCODING 'UTF8';"
set "PGPASSWORD=shotrack123"
echo Mengisi database (beberapa detik)...
"%PSQL%" -U shotrack -h 127.0.0.1 -d db_pos_coffeeshop -q -f "%~dp0database\db_pos_coffeeshop.sql" > "%~dp0database\impor.log" 2>&1
"%PSQL%" -U shotrack -h 127.0.0.1 -d db_pos_coffeeshop -tAc "SELECT count(*) FROM users" >nul 2>nul
if errorlevel 1 (
  echo [GAGAL] Database tidak terisi. Lihat database\impor.log
  pause
  exit /b 1
)

rem --- 7. Pengaturan backend (.env): kunci aplikasi + akun database ---
cd /d "%~dp0pos-backend"
if not exist ".env" copy /y ".env.example" ".env" >nul
powershell -NoProfile -Command "(Get-Content .env) -replace '^DB_USERNAME=.*','DB_USERNAME=shotrack' -replace '^DB_PASSWORD=.*','DB_PASSWORD=shotrack123' | Set-Content .env"
findstr /b /c:"APP_KEY=base64" .env >nul || "%PHP%" artisan key:generate --force
"%PHP%" artisan config:clear >nul

echo.
echo [SELESAI] Persiapan berhasil.
echo Berikutnya: jalankan 2_Jalankan_Server.bat, lalu 3_Jalankan_Aplikasi.bat
pause