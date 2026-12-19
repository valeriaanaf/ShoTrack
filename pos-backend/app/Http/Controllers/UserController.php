<?php

namespace App\Http\Controllers;

use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class UserController extends Controller
{
    /**
     * Endpoint daftar pengguna — Admin
     * Password otomatis tersembunyi ($hidden di model User).
     */
    public function index()
    {
        return User::orderBy('id')->get();
    }

    /**
     * Endpoint tambah pengguna — Admin
     */
    public function store(Request $request)
    {
        $data = $request->validate([
            'name'     => 'required|string|max:100',
            'username' => 'required|string|max:50|unique:users,username',
            'password' => 'required|string|min:6|max:100',
            'role'     => 'required|in:admin,kasir',
        ]);

        // Password di-hash otomatis oleh cast 'hashed' di model
        $user = User::create($data + ['is_active' => true]);

        return response()->json([
            'message' => "Pengguna {$user->name} berhasil ditambahkan.",
            'data'    => $user,
        ], 201);
    }

    /**
     * Endpoint ubah pengguna — Admin
     * Password boleh kosong (tidak diganti). is_active = nonaktifkan akun.
     */
    public function update(Request $request, User $user)
    {
        $data = $request->validate([
            'name'      => 'required|string|max:100',
            'username'  => ['required', 'string', 'max:50', Rule::unique('users', 'username')->ignore($user->id)],
            'password'  => 'nullable|string|min:6|max:100',
            'role'      => 'required|in:admin,kasir',
            'is_active' => 'required|boolean',
        ]);

        // Admin tidak boleh menonaktifkan / menurunkan dirinya sendiri
        if ($user->id === $request->user()->id && (! $data['is_active'] || $data['role'] !== 'admin')) {
            return response()->json(['message' => 'Tidak bisa menonaktifkan akun sendiri.'], 422);
        }

        // Password kosong = tetap pakai yang lama
        if (empty($data['password'])) {
            unset($data['password']);
        }

        $user->update($data);

        return response()->json([
            'message' => "Pengguna {$user->name} berhasil diperbarui.",
            'data'    => $user,
        ]);
    }
}