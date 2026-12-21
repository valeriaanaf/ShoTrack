<?php

use App\Http\Controllers\AuthController;
use App\Http\Controllers\CategoryController;
use App\Http\Controllers\DiscountController;
use App\Http\Controllers\ProductController;
use App\Http\Controllers\ReportController;
use App\Http\Controllers\SettingController;
use App\Http\Controllers\ShiftController;
use App\Http\Controllers\StockController;
use App\Http\Controllers\TransactionController;
use App\Http\Controllers\UserController;
use App\Http\Middleware\RoleMiddleware;
use Illuminate\Support\Facades\Route;

Route::post('/login', [AuthController::class, 'login'])->middleware('throttle:5,1'); // maks 5x per menit
Route::get('/media/{path}', function (string $path) {
    // Path sudah dibatasi regex di bawah (hanya folder qris/ dan products/)
    $file = storage_path('app/public/' . $path);
    abort_unless(file_exists($file), 404);
    return response()->file($file);
    })->where('path', '(qris|products)/[A-Za-z0-9._-]+');

Route::middleware('auth:sanctum')->group(function () {
    Route::post('/logout', [AuthController::class, 'logout']);
    Route::get('/me', [AuthController::class, 'me']);

    // Semua pengguna yang sudah login boleh melihat daftar
    Route::get('/categories', [CategoryController::class, 'index']);
    Route::get('/products', [ProductController::class, 'index']);
    Route::get('/discounts', [DiscountController::class, 'index']);
    Route::get('/settings', [SettingController::class, 'show']);

    // Khusus admin: tambah, ubah, hapus
    Route::middleware(RoleMiddleware::class . ':admin')->group(function () {
        Route::apiResource('categories', CategoryController::class)->except(['index', 'show']);
        // low-stock harus sebelum apiResource agar tidak dianggap {product}
        Route::get('/products/low-stock', [ProductController::class, 'lowStock']);
        Route::post('/products/{product}/image', [ProductController::class, 'uploadImage']);
        Route::delete('/products/{product}/image', [ProductController::class, 'deleteImage']);
        Route::apiResource('products', ProductController::class)->except(['index', 'show']);
        Route::put('/settings', [SettingController::class, 'update']);
        Route::post('/settings/qris', [SettingController::class, 'uploadQris']);
        Route::apiResource('discounts', DiscountController::class)->except(['index', 'show']);
        Route::apiResource('users', UserController::class)->only(['index', 'store', 'update']);
        Route::get('/reports/sales', [ReportController::class, 'sales']);
        Route::post('/stock-in', [StockController::class, 'store']);
    });

    // Shift & transaksi: admin dan kasir
    Route::middleware(RoleMiddleware::class . ':admin,kasir')->group(function () {
        Route::get('/shifts/current', [ShiftController::class, 'current']);
        Route::post('/shifts/open', [ShiftController::class, 'open']);
        Route::post('/shifts/close', [ShiftController::class, 'close']);
        Route::post('/transactions', [TransactionController::class, 'store']);
        Route::get('/transactions', [TransactionController::class, 'index']);
        Route::get('/transactions/{transaction}', [TransactionController::class, 'show']);
    });
});