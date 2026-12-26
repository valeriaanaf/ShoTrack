<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Product extends Model
{
    protected $fillable = [
        'category_id', 
        'code', 
        'name', 
        'price', 
        'track_stock', 
        'stock', 
        'min_stock', 
        'is_active',
        'image'
    ];

    protected $casts = [
        'price'         => 'decimal:2',
        'track_stock'   => 'boolean',
        'is_active'     => 'boolean',
    ];

    // Ikut dikirim di JSON agar aplikasi langsung dapat alamat gambar
    protected $appends = ['image_url'];

    /** Alamat gambar menu lewat route /api/media (null = belum ada gambar) */
    public function getImageUrlAttribute(): ?string
    {
        return $this->image ? url('api/media/' . $this->image) : null;
    }

    public function category()
    {
        return $this->belongsTo(Category::class);
    }
}
