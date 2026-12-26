<?php

namespace App\Http\Controllers;

use App\Models\Shift;
use App\Models\Transaction;
use Illuminate\Http\Request;

class ShiftController extends Controller
{
    /**
     * Shift aktif milik pengguna login (closed_at masih NULL).
     */
    private function aktif(Request $request): ?Shift
    {
        return Shift::where('user_id', $request->user()->id)
            ->whereNull('closed_at')
            ->latest('id')
            ->first();
    }

    /**
     * Penjualan shift dipisah per metode. Hanya tunai yang masuk laci kas,
     * QRIS masuk rekening sehingga tidak dihitung di kas seharusnya.
     * Mengembalikan [tunai, qris].
     */
    private function penjualan(Shift $shift): array
    {
        $per = Transaction::where('shift_id', $shift->id)
            ->selectRaw('payment_method, SUM(total) as jumlah')
            ->groupBy('payment_method')
            ->pluck('jumlah', 'payment_method');

        return [(float) ($per['tunai'] ?? 0), (float) ($per['qris'] ?? 0)];
    }

    /**
     * Endpoint shift saat ini — Admin & Kasir
     * Dipakai form Tutup Shift: kas awal, penjualan tunai/QRIS, kas seharusnya.
     */
    public function current(Request $request)
    {
        $shift = $this->aktif($request);

        if (! $shift) {
            return response()->json(['message' => 'Belum ada shift yang dibuka.', 'shift' => null]);
        }

        [$tunai, $qris] = $this->penjualan($shift);

        return response()->json([
            'shift'         => $shift,
            'cash_sales'    => $tunai,
            'qris_sales'    => $qris,
            'expected_cash' => (float) $shift->opening_cash + $tunai,
            'elapsed_minutes' => $shift->menitBerjalan(),
            'warn_hours'      => Shift::PERINGATAN_JAM,
            'block_hours'     => Shift::BLOKIR_JAM,
        ]);
    }

    /**
     * Endpoint buka shift — Admin & Kasir
     */
    public function open(Request $request)
    {
        $data = $request->validate(['opening_cash' => 'required|numeric|min:0']);

        // 409 = masih ada shift yang belum ditutup
        if ($this->aktif($request)) {
            return response()->json(['message' => 'Masih ada shift yang belum ditutup.'], 409);
        }

        $shift = Shift::create([
            'user_id'      => $request->user()->id,
            'opened_at'    => now(),
            'opening_cash' => $data['opening_cash'],
        ]);

        return response()->json([
            'message' => "Shift {$request->user()->name} berhasil dibuka dengan kas awal Rp "
                . number_format($data['opening_cash'], 0, ',', '.') . '.',
            'data' => $shift,
        ], 201);
    }

    /**
     * Endpoint tutup shift — Admin & Kasir
     * Selisih = kas akhir (hitungan fisik) - kas seharusnya (tunai saja).
     */
    public function close(Request $request)
    {
        $data = $request->validate([
            'closing_cash' => 'required|numeric|min:0',
            'note'         => 'nullable|string|max:255', // catatan penutupan
        ]);

        $shift = $this->aktif($request);

        if (! $shift) {
            return response()->json(['message' => 'Tidak ada shift yang aktif.'], 422);
        }

        [$tunai, $qris] = $this->penjualan($shift);
        $seharusnya = (float) $shift->opening_cash + $tunai;

        $shift->update([
            'closed_at'     => now(),
            'closing_cash'  => $data['closing_cash'],
            'expected_cash' => $seharusnya,
            'difference'    => $data['closing_cash'] - $seharusnya, // negatif = kurang
            'note'          => $data['note'] ?? null,
        ]);

        return response()->json([
            'message'    => "Shift {$request->user()->name} berhasil ditutup.",
            'cash_sales' => $tunai,
            'qris_sales' => $qris,
            'data'       => $shift,
        ]);
    }
}