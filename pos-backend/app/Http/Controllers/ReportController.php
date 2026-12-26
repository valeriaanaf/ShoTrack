<?php

namespace App\Http\Controllers;

use App\Models\Transaction;
use Carbon\Carbon;
use Illuminate\Http\Request;

class ReportController extends Controller
{
    /**
     * Endpoint laporan penjualan — Admin 
     * ?period=daily|monthly (wajib), ?date=2026-11-28 (opsional, default hari ini).
     */
    public function sales(Request $request)
    {
        $data = $request->validate([
            'period'    => 'required|in:daily,monthly',
            'date'      => 'nullable|date',
        ]);

        $tanggal = Carbon::parse($data['date'] ?? now());

        [$dari, $sampai] = $data['period'] === 'daily'
            ? [$tanggal->copy()->startOfDay(), $tanggal->copy()->endOfDay()]
            : [$tanggal->copy()->startOfMonth(), $tanggal->copy()->endOfMonth()];
        
        $q = Transaction::whereBetween('created_at', [$dari, $sampai]);

        // clone $q = salinan query, supaya tiap sum/count mulai dari kondisi yang sama
        return response()->json([
            'period'            => $data['period'],
            'from'              => $dari->toDateString(),
            'to'                => $sampai->toDateString(),
            'total_sales'       => (float) (clone $q)->sum('total'),
            'transaction_count' => (clone $q)->count(),
            'total_discount'    => (float) (clone $q)->sum('discount_amount'),
            'total_tax'         => (float) (clone $q)->sum('tax_amount'),
            'total_income' => (float) (clone $q)->sum('total') - (float) (clone $q)->sum('tax_amount'),
            'cash_total'  => (float) (clone $q)->where('payment_method', 'tunai')->sum('total'),
            'qris_total'  => (float) (clone $q)->where('payment_method', 'qris')->sum('total'),
            'transactions'      => (clone $q)->with('user:id,name')->latest('id')->get(),
        ]);
    }
}
