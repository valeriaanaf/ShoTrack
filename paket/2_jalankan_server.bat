@echo off
rem Menjalankan server API ShoTrack (biarkan jendela ini terbuka selama aplikasi dipakai)
title ShoTrack - Server
cd /d "%~dp0pos-backend"
if not exist ".env" (
  echo [GAGAL] Jalankan 1_Siapkan.bat dulu.
  pause
  exit /b 1
)
echo Server ShoTrack berjalan di http://127.0.0.1:8000 - JANGAN ditutup.
"%~dp0php\php.exe" artisan serve --host=127.0.0.1 --port=8000
pause