import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/theme.dart';
import 'pages/splash_page.dart';
import 'providers/attendance_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/collection_history_provider.dart';
import 'providers/collection_provider.dart';
import 'providers/dashboard_provider.dart';
import 'providers/expense_category_provider.dart';
import 'providers/expense_history_provider.dart';
import 'providers/expense_provider.dart';
import 'providers/order_list_provider.dart';
import 'providers/party_provider.dart';
import 'providers/product_provider.dart';

class SLHomeoPharmaApp extends StatelessWidget {
  const SLHomeoPharmaApp({super.key});
  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => AuthProvider()),
      ChangeNotifierProvider(create: (_) => AttendanceProvider()),
      ChangeNotifierProvider(create: (_) => DashboardProvider()),
      ChangeNotifierProvider(create: (_) => PartyProvider()),
      ChangeNotifierProvider(create: (_) => ProductProvider()),
      ChangeNotifierProvider(create: (_) => CartProvider()),
      ChangeNotifierProvider(create: (_) => CollectionProvider()),
      ChangeNotifierProvider(create: (_) => CollectionHistoryProvider()),
      ChangeNotifierProvider(create: (_) => ExpenseProvider()),
      ChangeNotifierProvider(create: (_) => ExpenseCategoryProvider()),
      ChangeNotifierProvider(create: (_) => ExpenseHistoryProvider()),
      ChangeNotifierProvider(create: (_) => OrderListProvider()),
    ],
    child: MaterialApp(
      title: 'SL HOMOEO PHARMA',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const SplashPage(),
    ),
  );
}
