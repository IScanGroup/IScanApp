import 'package:flutter/material.dart';
import '../services/app_settings_service.dart';
import 'first_time_setup_screen.dart';
import 'login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkInitialization();
  }

  Future<void> _checkInitialization() async {
    await Future.delayed(const Duration(seconds: 3));

    if (!mounted) return;

    final appSettingsService = AppSettingsService();
    final settings = await appSettingsService.getSettings();

    if (!mounted) return;

    if (settings == null || !settings.isInitialized) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const FirstTimeSetupScreen()),
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/images/iSCANLogo.png',
              width: 200,
              height: 200,
            ),
            const SizedBox(height: 24),
            Text(
              'iScan',
              style: TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF4DB6AC),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Inventory & Sales Management',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 48),
            CircularProgressIndicator(
              color: const Color(0xFF4DB6AC),
            ),
          ],
        ),
      ),
    );
  }
}
