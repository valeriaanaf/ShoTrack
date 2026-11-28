<?php

namespace App\Http\Controllers;

use App\Models\Setting;
use Illuminate\Http\Request;

class SettingController extends Controller
{
    /**
     * Endpoint pengaturan outlet — Admin & Kasir
     * Dipakai aplikasi untuk mengisi struk (nama kafe, alamat, Wi-Fi, pajak).
     * Tabel settings hanya punya satu baris, jadi cukup first().
     */
    public function show()
    {
        // firstOrFail = otomatis membalas 404 kalau barisnya belum ada
        return Setting::firstOrFail();
    }

    /**
     * Endpoint ubah pengaturan outlet — Admin
     */
    public function update(Request $request)
    {
        $data = $request->validate([
            'store_name' => 'required|string|max:100',
            'address' => 'nullable|string|max:255',
            'phone' => 'nullable|string|max:20',
            'wifi_name' => 'nullable|string|max:50',
            'wifi_password' => 'nullable|string|max:50',
            // nullable: kosong berarti tanpa pajak (dihitung 0% saat transaksi)
            'tax_percent' => 'nullable|numeric|min:0|max:100',
            'receipt_footer' => 'nullable|string|max:150',
        ]);

        $setting = Setting::firstOrFail();
        $setting->update($data);

        return response()->json([
            'message' => 'Pengaturan outlet berhasil diperbarui.',
            'data' => $setting,
        ]);
    }
}