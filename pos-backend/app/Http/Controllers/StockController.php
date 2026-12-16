<?php

namespace App\Http\Controllers;

use App\Models\Product;
use App\Models\StockMovement;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class StockController extends Controller
{
    /**
     * Endpoint stok masuk — Admin
     * Menambah stok menu yang dilacak stoknya dan mencatat pergerakan 'masuk'.
     */
    public function store(Request $request)
    {
        $data = $request->validate([
            'product_id' => 'required|integer|exists:products,id',
            'quantity' => 'required|integer|min:1',
            'note' => 'nullable|string|max:255',
        ]);

        return DB::transaction(function () use ($data, $request) {
            // lockForUpdate = kunci baris agar tidak bentrok dengan transaksi yang berjalan
            $p = Product::lockForUpdate()->findOrFail($data['product_id']);

            if (! $p->track_stock) {
                return response()->json(['message' => "Menu {$p->name} tidak memakai pelacakan stok."], 422);
            }

            $p->increment('stock', $data['quantity']);
            StockMovement::create([
                'product_id' => $p->id,
                'user_id' => $request->user()->id,
                'type' => 'masuk',
                'quantity' => $data['quantity'],
                'note' => $data['note'] ?? null,
            ]);

            return response()->json(['message' => "Stok {$p->name} bertambah {$data['quantity']}.", 'data' => $p->fresh()]);
        });
    }
}