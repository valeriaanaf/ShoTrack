<?php

namespace Database\Seeders;

use Illuminate\Database\Console\Seeds\WithoutModelEvents;
use Illuminate\Database\Seeder;
use App\Models\User;
use App\Models\Category;
use App\Models\Discount;
use App\Models\Product;
use App\Models\Setting;

class DatabaseSeeder extends Seeder
{
    use WithoutModelEvents;

    public function run(): void
    {
        User::create([
            'name' => 'Administrator',
            'username' => 'admin', 
            'password' => 'admin123', 
            'role' => 'admin'
        ]);
        User::create([
            'name' => 'Rina',
            'username' => 'kasir',
            'password' => 'kasir123',
            'role' => 'kasir'
        ]);

        $coffee = Category::create(['name' => 'Coffee']);
        $noncoffee = Category::create(['name' => 'Non-Coffee']);
        $makanan = Category::create(['name' => 'Makanan']);

        $menu = [
            [$coffee, 'MN-001',     'Caffe Latte',  25000, false],
            [$coffee, 'MN-002',     'Caramel Latte',31000, false],
            [$coffee, 'MN-003',     'Americano',    21000, false],
            [$coffee, 'MN-004',     'Cappucino',    28000, false],
            [$noncoffee, 'MN-005',  'Red Velvet', 25000, false],
            [$noncoffee, 'MN-006',  'Matcha',     28000, false],
            [$noncoffee, 'MN-007',  'Taro',       25000, false],
            [$noncoffee, 'MN-008',  'Vanilla',    25000, false],
            [$noncoffee, 'MN-009',  'Chocolate',  25000, false],
            [$noncoffee, 'MN-010',  'Strawberry', 25000, false],
            [$makanan, 'MN-011',    'Chicken Bowl',     25000, true],
            [$makanan, 'MN-012',    'Chicken Rockstar', 25000, true],
            [$makanan, 'MN-013',    'French Fries',     25000, true],
            [$makanan, 'MN-014',    'Nasi Goreng',      25000, true],
            [$makanan, 'MN-015',    'Mie Goreng',       25000, true],
            [$makanan, 'MN-016',    'Sate',             25000, true],
        ];

        foreach ($menu as [$cat, $code, $name, $price, $track]) {
            Product::create([
                'category_id' => $cat->id,
                'code' => $code,
                'name' => $name,
                'price' => $price,
                'track_stock' => $track,
                'stock' => $track ? 20 : 0,
                'min_stock' => $track ? 5 : 0,
            ]);
        }

        Discount::create([
            'name' => 'Promo 10%',
            'type' => 'persen',
            'value' => '10',
        ]);
        Discount::create([
            'name' => 'Potongan Rp 5.000',
            'type' => 'nominal',
            'value' => '5000',
        ]);

        Setting::create([
            'store_name' => '28 Coffee',
            'address' => 'Jl. Yogyakarta No. 1, Yogyakarta',
            'phone' => '087876770850',
            'wifi_name' => '28 Coffee',
            'wifi_password' => 'senyumduludongkak',
            'tax_percent' => 10,
            'receipt_footer' => "Terima kasih, sampai jumpa kembali!\n\n28 Coffee",
        ]);
    }
}