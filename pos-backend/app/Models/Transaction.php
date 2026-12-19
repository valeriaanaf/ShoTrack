<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Transaction extends Model
{
    public const UPDATED_AT = null;

    protected $fillable = [
        'invoice_no',
        'user_id',
        'shift_id',
        'discount_id',
        'order_type',
        'table_no',
        'customer_name',
        'subtotal',
        'discount_amount',
        'tax_amount',
        'total',
        'payment_method',
        'paid_amount',
        'change_amount',
    ];

    public function user()
    {
        return $this->belongsTo(User::class);
    }

    public function shift()
    {
        return $this->belongsTo(Shift::class);
    }

    public function discount()
    {
        return $this->belongsTo(Discount::class);
    }

    public function details()
    {
        return $this->hasMany(TransactionDetail::class);
    }
}