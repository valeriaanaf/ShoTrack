<?php

namespace App\Http\Controllers;

use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;

class AuthController extends Controller
{
    public function login(Request $request)
    {
        $data = $request->validate([
            'username' => 'required|string',
            'password' => 'required|string',
        ]);

        $user = User::where('username', $data['username'])->first();

        if (! $user || ! $user->is_active || ! Hash::check($data['password'], $user->password)) {
            return response()->json(['message' => 'Username atau password salah.'], 422);
        }

        // Di dalam login(), ganti return paling bawah menjadi:
        return response()->json([
            'message' => "Login berhasil. Selamat datang, {$user->name} ({$user->role}).",
            'token' => $user->createToken('mobile')->plainTextToken,
            'user' => $user,
        ]);
    }

    /**
     * Endpoint logout — Admin & Kasir
     * Menghapus token yang sedang dipakai.
     */
    public function logout(Request $request)
    {
        $nama = $request->user()->name; // ambil nama sebelum token dihapus

        $request->user()->currentAccessToken()->delete();

        return response()->json(['message' => "Logout berhasil. Sampai jumpa, {$nama}."]);
    }

    public function me(Request $request)
    {
        return $request->user();
    }
}
