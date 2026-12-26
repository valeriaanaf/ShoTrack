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
     */
    private function gagal(string $pesan): never
    {
        abort(response()->json(['message' => $pesan], 422));
    }

    /**
     * Endpoint buat transaksi — Admin & Kasir
     * Alur: validasi -> cek shift -> cek stok -> hitung diskon & pajak
     *       -> cek uang cukup -> simpan transaksi + detail -> kurangi stok.
     */
    public function store(Request $request)
    {
        // 1. Validasi data dari aplikasi
        $d = $request->validate([
            'items'              => 'required|array|min:1',
            'items.*.product_id' => 'required|integer|exists:products,id',
            'items.*.quantity'   => 'required|integer|min:1',
            'items.*.note'       => 'nullable|string|max:100',
            'order_type'         => 'required|in:dine_in,takeaway',
            'table_no'           => 'nullable|string|max:10',
            'customer_name'      => 'nullable|string|max:100',
            'discount_id'        => 'nullable|integer|exists:discounts,id',
            'payment_method'     => 'required|in:tunai,qris',
            // qris tidak perlu paid_amount (dianggap pas)
            'paid_amount'        => 'required_if:payment_method,tunai|nullable|numeric|min:0',
        ]);

        $trx = DB::transaction(function () use ($d, $request) {
            $user = $request->user();

            // 2. Wajib punya shift aktif
            $shift = Shift::where('user_id', $user->id)
                ->whereNull('closed_at')
                ->lockForUpdate()
                ->latest('id')
                ->first();

            if (! $shift) {
                $this->gagal('Buka shift terlebih dahulu.');
            } if ($shift->terblokir()) {
                $this->gagal('Shift sudah berjalan lebih dari ' . Shift::BLOKIR_JAM . ' jam. Tutup shift dan buka shift baru.');
            }

            // 3. Gabungkan baris menu yang sama
            $baris = collect($d['items'])->groupBy('product_id')->map(fn ($g) => [
                'product_id' => $g->first()['product_id'],
                'quantity'   => $g->sum('quantity'),
                'note'       => $g->first()['note'] ?? null,
            ]);

            $menu = Product::whereIn('id', $baris->keys())->lockForUpdate()->get()->keyBy('id');

            // 4. Cek menu aktif, stok, lalu hitung subtotal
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
                    'product'  => $p,
                    'quantity' => $b['quantity'],
                    'price'    => (float) $p->price, // harga disalin agar riwayat tidak berubah
                    'subtotal' => $sub,
                    'note'     => $b['note'],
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
                $nilaiDiskon = $diskon->type === 'persen'
                    ? round($subtotal * (float) $diskon->value / 100)
                    : min((float) $diskon->value, $subtotal);
            }

            // 6. Pajak dari (subtotal - diskon); kosong = 0%
            $persenPajak = (float) (Setting::value('tax_percent') ?? 0);
            $pajak = round(($subtotal - $nilaiDiskon) * $persenPajak / 100);
            $total = $subtotal - $nilaiDiskon + $pajak;

            // 7. QRIS = bayar pas; tunai harus cukup
            $bayar = $d['payment_method'] === 'qris' ? $total : (float) $d['paid_amount'];
            if ($bayar < $total) {
                $this->gagal('Uang yang dibayar kurang dari total.');
            }

            // 8. Nomor struk: INV-tanggal-urutan hari itu
            $urutan = Transaction::whereDate('created_at', now()->toDateString())->count() + 1;
            $trx = Transaction::create([
                'invoice_no'      => 'INV-' . now()->format('Ymd') . '-' . str_pad($urutan, 4, '0', STR_PAD_LEFT),
                'user_id'         => $user->id,
                'shift_id'        => $shift->id,
                'discount_id'     => $diskon?->id,
                'order_type'      => $d['order_type'],
                'table_no'        => $d['table_no'] ?? null,
                'customer_name'   => $d['customer_name'] ?? null,
                'subtotal'        => $subtotal,
                'discount_amount' => $nilaiDiskon,
                'tax_amount'      => $pajak,
                'total'           => $total,
                'payment_method'  => $d['payment_method'], // tunai | qris (tampil di struk)
                'paid_amount'     => $bayar,
                'change_amount'   => $bayar - $total,
            ]);

            // 9. Simpan detail, kurangi stok menu yang dilacak
            foreach ($rincian as $r) {
                $trx->details()->create([
                    'product_id' => $r['product']->id,
                    'quantity'   => $r['quantity'],
                    'price'      => $r['price'],
                    'subtotal'   => $r['subtotal'],
                    'note'       => $r['note'],
                ]);

                if ($r['product']->track_stock) {
                    $r['product']->decrement('stock', $r['quantity']);
                    StockMovement::create([
                        'product_id' => $r['product']->id,
                        'user_id'    => $user->id,
                        'type'       => 'keluar',
                        'quantity'   => $r['quantity'],
                        'note'       => 'Penjualan ' . $trx->invoice_no,
                    ]);
                }
            }

            return $trx;
        });

        return response()->json([
            'message'     => "Transaksi {$trx->invoice_no} berhasil disimpan.",
            'transaction' => $trx->load('details.product', 'user:id,name', 'discount'),
            'store'       => Setting::first(),
        ], 201);
    }

    /**
     * Endpoint riwayat penjualan — Admin & Kasir
     * Filter: ?date=2026-11-28 (default hari ini). Kasir hanya melihat miliknya.
     */
    public function index(Request $request)
    {
        $request->validate(['date' => 'nullable|date']);
        $tanggal = $request->filled('date') ? Carbon::parse($request->date) : now();

        $q = Transaction::with('user:id,name')
            ->whereBetween('created_at', [$tanggal->copy()->startOfDay(), $tanggal->copy()->endOfDay()])
            ->latest('id');

        if ($request->user()->role === 'kasir') {
            $q->where('user_id', $request->user()->id);
        }

        return $q->get();
    }

    /**
     * Endpoint detail transaksi / struk virtual — Admin & Kasir
     */
    public function show(Request $request, Transaction $transaction)
    {
        if ($request->user()->role === 'kasir' && $transaction->user_id !== $request->user()->id) {
            return response()->json(['message' => 'Tidak punya akses ke struk ini.'], 403);
        }

        return response()->json([
            'transaction' => $transaction->load('details.product', 'user:id,name', 'discount'),
            'store'       => Setting::first(),
        ]);
    }
}