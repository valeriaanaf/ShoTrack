<?php

namespace App\Http\Controllers;

use App\Models\Setting;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

class SettingController extends Controller
{
    /**
     * Endpoint pengaturan outlet — Admin & Kasir
     * Dipakai aplikasi untuk struk dan gambar QRIS. Tabel hanya satu baris.
     */
    public function show()
    {
        return Setting::firstOrFail();
    }

    /**
     * Endpoint ubah pengaturan outlet — Admin
     */
    public function update(Request $request)
    {
        $data = $request->validate([
            'store_name'     => 'required|string|max:100',
            'address'        => 'nullable|string|max:255',
            'phone'          => 'nullable|string|max:20',
            'wifi_name'      => 'nullable|string|max:50',
            'wifi_password'  => 'nullable|string|max:50',
            'tax_percent'    => 'nullable|numeric|min:0|max:100',
            'receipt_footer' => 'nullable|string|max:150',
        ]);

        $setting = Setting::firstOrFail();
        $setting->update($data);

        return response()->json([
            'message' => 'Pengaturan outlet berhasil diperbarui.',
            'data'    => $setting,
        ]);
    }

    /**
     * Endpoint unggah gambar QRIS — Admin
     * Form-data: qris (file gambar). Gambar lama dihapus.
     */
    public function uploadQris(Request $request)
    {
        $request->validate(['qris' => 'required|image|mimes:png,jpg,jpeg|max:2048']);

        $setting = Setting::firstOrFail();

        // Hapus gambar lama agar penyimpanan tidak menumpuk
        if ($setting->qris_image) {
            Storage::disk('public')->delete($setting->qris_image);
        }

        $setting->update([
            'qris_image' => $request->file('qris')->store('qris', 'public'),
        ]);

        return response()->json([
            'message' => 'Gambar QRIS berhasil diunggah.',
            'data'    => $setting,
        ]);
    }
}