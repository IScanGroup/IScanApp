import 'package:flutter/material.dart';
import 'database/database_helper.dart';
import 'package:IScan/screens/home_screen.dart';
import 'package:IScan/screens/sales_report.dart';
import 'package:IScan/screens/transaction_history.dart';
import 'package:IScan/screens/product_list.dart';
import 'screens/splash_screen.dart';
import 'database/seed_data.dart'; // tala
import 'services/product_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DatabaseHelper.instance.database;
  await SeedData.seedDatabase(); // tala

  // Fix any existing negative stock quantities
  final productService = ProductService();
  await productService.fixNegativeStock();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'IScan',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4DB6AC),
          primary: const Color(0xFF4DB6AC),
          secondary: const Color(0xFF26A69A),
        ),
        useMaterial3: true,
      ),
      home: const SplashScreen(),
      routes: {
        '/home': (context) => const HomeScreen(),
        '/transaction-history': (context) => const TransactionHistoryScreen(),
        '/sales-report': (context) => SalesReportScreen(),
        '/products': (context) => ProductListScreen(),
      },
    );
  }
}
