<?php

namespace App\Http\Controllers;

use App\Models\Discount;
use Illuminate\Http\Request;

class DiscountController extends Controller
{
    /**
     * Endpoint daftar diskon — Admin & Kasir
     * Kasir hanya melihat diskon aktif, admin melihat semua.
     */
    public function index(Request $request)
    {
        $q = Discount::orderBy('name');

        if ($request->user()->role !== 'admin') {
            $q->where('is_active', true);
        }

        return $q->get();
    }

    /**
     * Aturan validasi, pakai bersama oleh store() dan update()
     */
    private function rules(): array
    {
        return [
            'name'      => 'required|string|max:100',
            'type'      => 'required|in:persen,nominal',
            'value'     => 'required|numeric|min:0',
            'is_active' => 'required|boolean'
        ];
    }

    /**
     * Aturan tambahan yang tidak bisa ditulis di rules()
     * diskon persen tidak boleh lebih dari 100%
     */
    private function cekPersen(array $data):void 
    {
        if ($data['type'] === 'persen' && $data['value'] > 100) {
            // abort(response) = hentikan proses dan kirim balasan ini langsung
            abort(response()->json([
                'message' => 'Diskon persen maksimal 100%.'
            ], 422));
        }
    }

    /**
     * Endpoint tambah diskon — Admin
     */
    public function store(Request $request) 
    {
        $data = $request->validate($this->rules());
        $this->cekPersen($data);

        $discount = Discount::create($data);

        return response()->json([
            'message' => "Diskon {$discount->name} berhasil ditambahkan.",
            'data' => $discount,
        ], 201);
    }

    /**
     * Endpoint ubah diskon — Admin
     */
    public function update(Request $request, Discount $discount)
    {
        $data = $request->validate($this->rules());
        $this->cekPersen($data);

        $namaLama = $discount->name;
        $discount->update($data);

        $pesan  = $namaLama === $discount->name
            ? "Diskon {$discount->name} berhasil diubah."
            : "Diskon {$namaLama} berhasil diubah menjadi {$discount->name}.";

        return response()->json([
            'message' => $pesan, 'data' => $discount
        ]);
    }

    /**
     * Endpoint hapus diskon - Admin
     * Transaksi lama aman: kolom discount_id di transactions otomatis jadi kosong (nullOnDelete)
     */
    public function destroy(Discount $discount)
    {
        $nama = $discount->name;
        $discount->delete();

        return response()->json([
            'message' => "Diskon {$nama} berhasil dihapus."
        ]);
    }
}