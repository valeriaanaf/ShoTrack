import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'admin/discount_tab.dart';
import 'admin/menu_tab.dart';
import 'admin/setting_tab.dart';
import 'admin/stock_tab.dart';
import 'admin/user_tab.dart';

/// Layar Kelola Data (admin): Menu, Diskon, Stok, Pengguna, Outlet.
class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Kelola Data'),
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.center,
            labelColor: AppColors.navy,
            unselectedLabelColor: AppColors.textSoft,
            indicatorColor: AppColors.amber,
            dividerColor: AppColors.line,
            labelStyle: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            tabs: [
              Tab(text: 'Menu'),
              Tab(text: 'Diskon'),
              Tab(text: 'Stok'),
              Tab(text: 'Pengguna'),
              Tab(text: 'Outlet'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            MenuTab(),
            DiscountTab(),
            StockTab(),
            UserTab(),
            SettingTab(),
          ],
        ),
      ),
    );
  }
}
