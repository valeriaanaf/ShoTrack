<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Shift extends Model
{
    /** Lewat batas ini aplikasi bertanya "shift masih sama?" (jam) */
    public const PERINGATAN_JAM = 12;

    /** Lewat batas ini transaksi ditolak server (jam) */
    public const BLOKIR_JAM = 13;

    protected $fillable = [
        'user_id',
        'opened_at',
        'closed_at',
        'opening_cash',
        'closing_cash',
        'expected_cash',
        'difference',
        'note'
    ];

    protected $casts = [
        'opened_at' => 'datetime',
        'closed_at' => 'datetime',
    ];

    public function user()
    {
        return $this->belongsTo(User::class);
    }

    /**
     * Lama shift berjalan dalam menit, dihitung dari jam server
     * (bukan jam perangkat kasir, supaya tidak bisa diakali).
     */
    public function menitBerjalan(): int
    {
        return max(0, intdiv(now()->getTimestamp() - $this->opened_at->getTimestamp(), 60));
    }

    /** Shift sudah melewati batas blokir? */
    public function terblokir(): bool
    {
        return $this->menitBerjalan() >= self::BLOKIR_JAM * 60;
    }
}