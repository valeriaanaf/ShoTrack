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
        'receipt_footer'
    ];

    protected $casts = [
        'tax_percent' => 'decimal:2'
    ];
}
