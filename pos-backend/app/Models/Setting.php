<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Setting extends Model
{
    protected $fillable = [
        'store_name',
        'address',
        'phone',
        'wifi_name',
        'wifi_password',
        'tax_percent',
        'receipt_footer',
        'qris_image', // path gambar QRIS
    ];

    protected $casts = [
        'tax_percent' => 'decimal:2',
    ];

    // Ikut dikirim di JSON agar aplikasi langsung dapat alamat gambar
    protected $appends = ['qris_url'];

    /** Alamat lengkap gambar QRIS (null kalau belum diunggah) */
    public function getQrisUrlAttribute(): ?string
    {
        return $this->qris_image ? url('api/media/' . $this->qris_image) : null;
    }
}