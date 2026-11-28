<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use App\Models\Category;

class CategoryController extends Controller
{
    public function index()
    {
        return Category::orderBy('name')->get();
    }

    /**
     * Endpoint tambah kategori — Admin
     * Balasan: pesan yang menyebut nama + data kategori baru.
     */
    public function store(Request $request)
    {
        $data = $request->validate(['name' => 'required|string|max:100']);

        $category = Category::create($data);

        // 201 = Created
        return response()->json([
            'message' => "Kategori {$category->name} berhasil ditambahkan.",
            'data' => $category,
        ], 201);
    }

    /**
     * Endpoint ubah kategori — Admin
     * Pesan menampilkan nama lama dan nama baru.
     */
    public function update(Request $request, Category $category)
    {
        $data = $request->validate(['name' => 'required|string|max:100']);

        $namaLama = $category->name; // simpan dulu, karena setelah update nilainya berganti
        $category->update($data);

        return response()->json([
            'message' => "Kategori {$namaLama} berhasil diubah menjadi {$category->name}.",
            'data' => $category,
        ]);
    }

    /**
     * Endpoint hapus kategori — Admin
     * Ditolak (409) kalau kategori masih dipakai oleh menu.
     */
    public function destroy(Category $category)
    {
        if ($category->products()->exists()) {
            return response()->json([
                'message' => "Kategori {$category->name} tidak bisa dihapus karena masih dipakai oleh menu.",
            ], 409);
        }

        $nama = $category->name; // simpan nama sebelum datanya dihapus
        $category->delete();

        return response()->json(['message' => "Kategori {$nama} berhasil dihapus."]);
    }
}
