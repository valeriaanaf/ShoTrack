<?php

namespace App\Http\Controllers;

use App\Models\Product;
use App\Models\TransactionDetail;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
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
        $q = Product::with('category')->orderBy('name');

        // Kasir (atau admin yang minta ?active=1) hanya menu yang aktif
        if ($request->user()->role !== 'admin' || $request->boolean('active')) {
            $q->where('is_active', true);
        }

        if ($request->filled('category_id')) {
            $q->where('category_id', $request->category_id);
        }

        return $q->get();
    }

    /**
     * Endpoint peringatan stok menipis — Admin
     */
    public function lowStock()
    {
        return Product::where('track_stock', true)
            ->whereColumn('stock', '<=', 'min_stock')
            ->orderBy('name')
            ->get();
    }

    /**
     * Aturan validasi, dipakai bersama oleh store() dan update().
     */
    private function rules(?Product $product = null): array
    {
        return [
            'category_id' => 'required|integer|exists:categories,id',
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
     */
    public function update(Request $request, Product $product)
    {
        $namaLama = $product->name;
        $product->update($request->validate($this->rules($product)));

        $pesan = $namaLama === $product->name
            ? "Menu {$product->name} berhasil diubah."
            : "Menu {$namaLama} berhasil diubah menjadi {$product->name}.";

        return response()->json(['message' => $pesan, 'data' => $product]);
    }

    /**
     * Endpoint unggah gambar menu — Admin
     * Form-data: image (png/jpg, maks 2 MB). Gambar lama otomatis diganti.
     */
    public function uploadImage(Request $request, Product $product)
    {
        $request->validate(['image' => 'required|image|mimes:png,jpg,jpeg|max:2048']);

        // Hapus file lama agar penyimpanan tidak menumpuk
        if ($product->image) {
            Storage::disk('public')->delete($product->image);
        }
        $product->update([
            'image' => $request->file('image')->store('products', 'public'),
        ]);

        return response()->json([
            'message' => "Gambar menu {$product->name} berhasil diunggah.",
            'data' => $product,
        ]);
    }

    /**
     * Endpoint hapus gambar menu — Admin
     * Setelah dihapus, aplikasi kembali memakai ikon kategori.
     */
    public function deleteImage(Product $product)
    {
        if ($product->image) {
            Storage::disk('public')->delete($product->image);
            $product->update(['image' => null]);
        }

        return response()->json([
            'message' => "Gambar menu {$product->name} berhasil dihapus.",
            'data' => $product,
        ]);
    }

    /**
     * Endpoint hapus menu — Admin
     * Menu yang sudah pernah terjual tidak boleh dihapus (riwayat harus utuh).
     */
    public function destroy(Product $product)
    {
        if (TransactionDetail::where('product_id', $product->id)->exists()) {
            return response()->json([
                'message' => "Menu {$product->name} sudah dipakai transaksi, nonaktifkan saja.",
            ], 409);
        }

        $nama = $product->name;
        $gambar = $product->image;
        $product->delete();

        // File gambar ikut dihapus setelah menu terhapus
        if ($gambar) {
            Storage::disk('public')->delete($gambar);
        }

        return response()->json(['message' => "Menu {$nama} berhasil dihapus."]);
    }
}