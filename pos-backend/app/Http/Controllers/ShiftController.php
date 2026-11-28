<?php

namespace App\Http\Controllers;

use App\Models\Shift;
use App\Models\Transaction;
use Illuminate\Http\Request;

class ShiftController extends Controller
{
    /**
     * Mencari shift yang masih aktif milik pengguna yang login.
     * Shift aktif = kolom closed_at masih kosong (NULL).
     */
    private function aktif(Request $request): ?Shift
    {
        return Shift::where('user_id', $request->user()->id)
            ->whereNull('closed_at')
            ->latest('id')
            ->first();
    }

    /**
     * Endpoint shift saat ini — Admin & Kasir
     * Dipakai form Tutup Shift: kas awal, penjualan, dan kas seharusnya.
     */
    public function current(Request $request)
    {
        $shift = $this->aktif($request);

        if (! $shift) {
            return response()->json(['message' => 'Belum ada shift yang dibuka.', 'shift' => null]);
        }

        // Total penjualan selama shift ini berjalan
        $penjualan = (float) Transaction::where('shift_id', $shift->id)->sum('total');

        return response()->json([
            'shift'         => $shift,
            'cash_sales'    => $penjualan,
            'expected_cash' => (float) $shift->opening_cash + $penjualan, // kas awal + penjualan
        ]);
    }

    /**
     * Endpoint buka shift — Admin & Kasir
     * Satu pengguna hanya boleh punya satu shift aktif.
     */
    public function open(Request $request)
    {
        $data = $request->validate(['opening_cash' => 'required|numeric|min:0']);

        // 409 = Conflict: masih ada shift yang belum ditutup
        if ($this->aktif($request)) {
            return response()->json(['message' => 'Masih ada shift yang belum ditutup.'], 409);
        }

        $shift = Shift::create([
            'user_id'       => $request->user()->id,
            'opened_at'     => now(),
            'opening_cash'  => $data['opening_cash'],
        ]);

        return response()->json([
            'message' => "Shift {$request->user()->name} berhasil dibuka dengan kas awal Rp "
                . number_format($data['opening_cash'], 0, ',', '.') . '.',
            'data' => $shift,
        ], 201);
    }

    /**
     * Endpoint tutup shift — Admin & Kasir
     * Selisih = kas akhir (hitungan fisik) - kas seharusnya.
     */
    public function close(Request $request)
    {
        $data = $request->validate(['closing_cash' => 'required|numeric|min:0']);

        $shift = $this->aktif($request);

        if (! $shift) {
            return response()->json(['message' => 'Tidak ada shift yang aktif.'], 422);
        }

        $penjualan = (float) Transaction::where('shift_id', $shift->id)->sum('total');
        $seharusnya = (float) $shift->opening_cash + $penjualan;

        $shift->update([
            'closed_at'     => now(), // mengisi closed_at = shift dianggap selesai
            'closing_cash'  => $data['closing_cash'],
            'expected_cash' => $seharusnya,
            'difference'    => $data['closing_cash'] - $seharusnya, // negatif = kurang, positif = lebih
        ]);

        return response()->json([
            'message'       => "Shift {$request->user()->name} berhasil ditutup.",
            'cash_sales'    => $penjualan,
            'data'          => $shift,
        ]);
    }
}