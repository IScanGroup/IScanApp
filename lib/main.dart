import 'package:flutter/material.dart';
import 'database/database_helper.dart';
import 'package:iscan/screens/home_screen.dart';
import 'package:iscan/screens/sales_report_screen.dart';
import 'screens/splash_screen.dart';
import 'database/seed_data.dart'; // tala

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DatabaseHelper.instance.database;
  await SeedData.seedDatabase(); // tala
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'iScan',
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
        '/transaction-history': (context) => const SalesReportScreen(),
      },
    );
  }
}