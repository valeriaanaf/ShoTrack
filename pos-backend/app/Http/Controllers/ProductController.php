<?php

namespace App\Http\Controllers;

use App\Models\Product;
use App\Models\TransactionDetail;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class ProductController extends Controller
{
    /**
     * Endpoint daftar menu — Admin & Kasir
     * Kasir hanya melihat menu aktif, admin melihat semua.
     * Filter opsional: ?category_id=1 dan ?active=1
     */
    public function index(Request $request)
    {
        // with('category') = ambil data kategori sekaligus (hindari query berulang)
        $q = Product::with('category')->orderBy('name');

        // Kasir (atau admin yang minta ?active=1) hanya menu yang aktif
        if ($request->user()->role !== 'admin' || $request->boolean('active')) {
            $q->where('is_active', true);
        }

        // Filter per kategori kalau parameter category_id dikirim
        if ($request->filled('category_id')) {
            $q->where('category_id', $request->category_id);
        }

        return $q->get();
    }

    /**
     * Endpoint peringatan stok menipis — Admin
     * Menu yang dilacak stoknya dan stok <= batas minimum.
     */
    public function lowStock()
    {
        // whereColumn = membandingkan dua kolom di baris yang sama
        return Product::where('track_stock', true)
            ->whereColumn('stock', '<=', 'min_stock')
            ->orderBy('name')
            ->get();
    }

    /**
     * Aturan validasi, dipakai bersama oleh store() dan update().
     * $product diisi saat update agar kode miliknya sendiri tidak dianggap kembar.
     */
    private function rules(?Product $product = null): array
    {
        return [
            // exists = kategori harus benar-benar ada di tabel categories
            'category_id' => 'required|integer|exists:categories,id',
            // unique = kode tidak boleh kembar; ignore = kecuali milik menu ini sendiri
            'code' => ['required', 'string', 'max:30', Rule::unique('products', 'code')->ignore($product?->id)],
            'name' => 'required|string|max:150',
            'price' => 'required|numeric|min:0',
            'track_stock' => 'required|boolean',
            'stock' => 'required|integer|min:0',
            'min_stock' => 'required|integer|min:0',
            'is_active' => 'required|boolean',
        ];
    }

    /**
     * Endpoint tambah menu — Admin
     */
    /**
     * Endpoint tambah menu — Admin
     */
    public function store(Request $request)
    {
        $product = Product::create($request->validate($this->rules()));

        return response()->json([
            'message' => "Menu {$product->name} berhasil ditambahkan.",
            'data' => $product,
        ], 201);
    }

    /**
     * Endpoint ubah menu — Admin
     * Product $product diisi otomatis dari {product} di URL (route model binding).
     */
    public function update(Request $request, Product $product)
    {
        $namaLama = $product->name;
        $product->update($request->validate($this->rules($product)));

        // Kalau nama tidak berubah, cukup sebut satu nama
        $pesan = $namaLama === $product->name
            ? "Menu {$product->name} berhasil diubah."
            : "Menu {$namaLama} berhasil diubah menjadi {$product->name}.";

        return response()->json(['message' => $pesan, 'data' => $product]);
    }

    /**
     * Endpoint hapus menu — Admin
     * Menu yang sudah pernah terjual tidak boleh dihapus (riwayat transaksi harus utuh).
     */
    public function destroy(Product $product)
    {
        if (TransactionDetail::where('product_id', $product->id)->exists()) {
            return response()->json([
                'message' => "Menu {$product->name} sudah dipakai transaksi, nonaktifkan saja.",
            ], 409);
        }

        $nama = $product->name;
        $product->delete();

        return response()->json(['message' => "Menu {$nama} berhasil dihapus."]);
    }
}