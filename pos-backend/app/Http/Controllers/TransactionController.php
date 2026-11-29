<?php

namespace App\Http\Controllers;

use Carbon\Carbon;
use App\Models\Discount;
use App\Models\Product;
use App\Models\Setting;
use App\Models\Shift;
use App\Models\StockMovement;
use App\Models\Transaction;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class TransactionController extends Controller
{
    /**
     * Menghentikan proses dan membalas 422 dengan pesan tertentu.
     * Return type "never" = fungsi ini tidak pernah kembali (selalu berhenti).
     */
    private function gagal(string $pesan): never
    {
        abort(response()->json(['message' => $pesan], 422));
    }

    /**
     * Endpoint buat transaksi — Admin & Kasir
     *
     * Alur: validasi -> cek shift -> cek stok -> hitung diskon & pajak
     *       -> cek uang cukup -> simpan transaksi + detail -> kurangi stok.
     * Semua dibungkus DB::transaction: kalau satu langkah gagal, semuanya dibatalkan.
     */
    public function store(Request $request)
    {
        // 1. Validasi bentuk data yang dikirim aplikasi
        $d = $request->validate([
            'items'              => 'required|array|min:1',
            'items.*.product_id' => 'required|integer|exists:products,id',
            'items.*.quantity'   => 'required|integer|min:1',
            'items.*.note'       => 'nullable|string|max:100',
            'order_type'         => 'required|in:dine_in,takeaway',
            'table_no'           => 'nullable|string|max:10',
            'customer_name'      => 'nullable|string|max:100',
            'discount_id'        => 'nullable|integer|exists:discounts,id',
            'paid_amount'        => 'required|numeric|min:0',
        ]);

        $trx = DB::transaction(function () use ($d, $request) {
            $user = $request->user();

            // 2. Kasir wajib punya shift aktif (closed_at masih kosong)
            $shift = Shift::where('user_id', $user->id)
                ->whereNull('closed_at')
                ->lockForUpdate() // kunci baris agar tidak bentrok dengan proses lain
                ->latest('id')
                ->first();

            if (! $shift) {
                $this->gagal('Buka shift terlebih dahulu.');
            }

            // 3. Gabungkan baris menu yang sama (misal Latte dua kali) jadi satu
            $baris = collect($d['items'])->groupBy('product_id')->map(fn ($g) => [
                'product_id' => $g->first()['product_id'],
                'quantity'   => $g->sum('quantity'),
                'note'       => $g->first()['note'] ?? null,
            ]);

            // Ambil semua menu sekaligus dan kunci barisnya selama transaksi berjalan
            $menu = Product::whereIn('id', $baris->keys())->lockForUpdate()->get()->keyBy('id');

            // 4. Cek menu aktif, cek stok, lalu hitung subtotal
            $subtotal = 0;
            $rincian = [];
            foreach ($baris as $b) {
                $p = $menu[$b['product_id']];

                if (! $p->is_active) {
                    $this->gagal("Menu {$p->name} tidak aktif.");
                }
                if ($p->track_stock && $p->stock < $b['quantity']) {
                    $this->gagal("Stok {$p->name} tidak cukup (tersisa {$p->stock}).");
                }

                $sub = (float) $p->price * $b['quantity'];
                $subtotal += $sub;
                $rincian[] = [
                    'product'   => $p,
                    'quantity'  => $b['quantity'],
                    'price'     => (float) $p->price, // harga disalin: riwayat tidak berubah kalau harga menu naik
                    'subtotal'  => $sub,
                    'note'      => $b['note'],
                ];
            }

            // 5. Hitung diskon (kalau ada)
            $diskon = null;
            $nilaiDiskon = 0;
            if (! empty($d['discount_id'])) {
                $diskon = Discount::where('is_active', true)->find($d['discount_id']);
                if (! $diskon) {
                    $this->gagal('Diskon tidak tersedia.');
                }
                // persen: subtotal x persen / 100; nominal: potongan tetap, tidak boleh melebihi subtotal
                $nilaiDiskon = $diskon->type === 'persen'
                    ? round($subtotal * (float) $diskon->value / 100)
                    : min((float) $diskon->value, $subtotal);
            }

            // 6. Hitung pajak dari (subtotal - diskon). tax_percent kosong dianggap 0%
            $persenPajak = (float) (Setting::value('tax_percent') ?? 0);
            $pajak = round(($subtotal - $nilaiDiskon) * $persenPajak / 100);
            $total = $subtotal - $nilaiDiskon + $pajak;

            // 7. Uang yang dibayar harus cukup
            if ($d['paid_amount'] < $total) {
                $this->gagal('Uang yang dibayar kurang dari total.');
            }

            // 8. Nomor struk: INV-tanggal-urutan hari itu (contoh INV-20261128-0001)
            $urutan = Transaction::whereDate('created_at', now()->toDateString())->count() + 1;
            $trx = Transaction::create([
                'invoice_no' => 'INV-' . now()->format('Ymd') . '-' . str_pad($urutan, 4, '0', STR_PAD_LEFT),
                'user_id'           => $user->id,
                'shift_id'          => $shift->id,
                'discount_id'       => $diskon?->id,
                'order_type'        => $d['order_type'],
                'table_no'          => $d['table_no'] ?? null,
                'customer_name'     => $d['customer_name'] ?? null,
                'subtotal'          => $subtotal,
                'discount_amount'   => $nilaiDiskon,
                'tax_amount'        => $pajak,
                'total'             => $total,
                'payment_method'    => 'tunai',
                'paid_amount'       => $d['paid_amount'],
                'change_amount'     => $d['paid_amount'] - $total,
            ]);

            // 9. Simpan tiap baris menu, lalu kurangi stok untuk menu yang dilacak stoknya
            foreach ($rincian as $r) {
                $trx->details()->create([
                    'product_id'    => $r['product']->id,
                    'quantity'      => $r['quantity'],
                    'price'         => $r['price'],
                    'subtotal'      => $r['subtotal'],
                    'note'          => $r['note'],
                ]);

                if ($r['product']->track_stock) {
                    $r['product']->decrement('stock', $r['quantity']);
                    StockMovement::create([
                        'product_id'    => $r['product']->id,
                        'user_id'       => $user->id,
                        'type'          => 'keluar',
                        'quantity'      => $r['quantity'],
                        'note'          => 'Penjualan ' . $trx->invoice_no,
                    ]);
                }
            }

            return $trx;
        });

        // 201 = Created. 'store' dikirim juga agar aplikasi bisa langsung membuat struk virtual
        return response()->json([
            'message'       => "Transaksi {$trx->invoice_no} berhasil disimpan.",
            'transaction'   => $trx->load('details.product', 'user:id,name', 'discount'),
            'store'         => Setting::first(),
        ], 201);
    }

    /**
     * Endpoint riwayat penjualan — Admin & Kasir
     * Filter tanggal: ?date=2026-11-28 (default hari ini). kasir hanya melihat transaksinya sendiri.
     */
    public function index(Request $request)
    {
        $request->validate(['date' => 'nullable|date']);
        $tanggal = $request->filled('date') ? Carbon::parse($request->date) : now();

        // Ambil transaksi dari awal sampai akhir hari yang dipilih
        $q = Transaction::with('user:id,name')
            ->whereBetween('created_at', [$tanggal->copy()->startOfDay(), $tanggal->copy()->endOfDay()])
            ->latest('id');

        // Kasir dibatasi ke transaksinya sendiri
        if ($request->user()->role === 'kasir') {
            $q->where('user_id', $request->user()->id);
        }

        return $q->get();
    }

    /**
     * Endpoint detail transaksi / struk virtual — Admin & Kasir
     * Membawa data outlet (nama, alamat, Wi-Fi) agar aplikasi bisa langsung membuat struk.
     */
    public function show(Request $request, Transaction $transaction)
    {
        // Kasir tidak boleh membuka struk milik kasir lain
        if ($request->user()->role === 'kasir' && $transaction->user_id !== $request->user()->id) {
            return response()->json(['message' => 'Tidak punya akses ke struk ini.'], 403);
        }

        return response()->json([
            'transaction'   => $transaction->load('details.product', 'user:id,name', 'discount'),
            'store'         => Setting::first(),
        ]);
    }
}