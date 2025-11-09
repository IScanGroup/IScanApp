import 'package:flutter/material.dart';
import '../services/app_settings_service.dart';

class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({super.key});

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen> {
  String _storeName = 'Loading...';
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadStoreName();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _loadStoreName() async {
    final appSettingsService = AppSettingsService();
    final settings = await appSettingsService.getSettings();
    if (settings != null && mounted) {
      setState(() {
        _storeName = settings.storeName;
      });
    }
  }

  void _onProductsTapped() {
    print('Products tapped');
    // TODO: Navigate to Products screen
  }

  void _onSalesReportTapped() {
    print('Sales Report tapped');
    // TODO: Navigate to Sales Report screen
  }

  void _onTransactionsTapped() {
    print('Transactions tapped');
    // TODO: Navigate to Transactions screen
  }

  void _onBottomNavTapped(int index) {
    if (index == 1) {
      // Scanner button (center)
      print('Scanner tapped');
      // TODO: Open scanner
      return;
    }
    
    setState(() {
      _selectedIndex = index;
    });

    if (index == 0) {
      // Home - already on home
      print('Home tapped');
    } else if (index == 2) {
      // Profile
      print('Profile tapped');
      // TODO: Navigate to profile
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF148654),
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu, color: Colors.white),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: Center(
          child: Image.asset(
            'assets/images/iSCANLogo.png',
            height: 40,
            errorBuilder: (context, error, stackTrace) {
              // Temporary logo placeholder if image not found
              return const Text(
                'LOGO',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              );
            },
          ),
        ),
        actions: const [
          // Empty container to keep logo centered
          SizedBox(width: 48),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(
                color: Color(0xFF148654),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    _storeName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.home),
              title: const Text('Home'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.settings),
              title: const Text('Settings'),
              onTap: () {
                Navigator.pop(context);
                // TODO: Navigate to settings
              },
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Logout'),
              onTap: () {
                Navigator.pop(context);
                // TODO: Handle logout
              },
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              // Welcome Text
              const Padding(
                padding: EdgeInsets.only(top: 8.0, bottom: 12.0),
                child: Text(
                  'Welcome to IScan!',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF148654),
                  ),
                ),
              ),
              
              // Products Button (Big Square)
              Expanded(
                child: AspectRatio(
                  aspectRatio: 1.0, // 1:1 square ratio
                  child: _buildProductsCard(),
                ),
              ),
              const SizedBox(height: 8),
              
              // Sales Report and Transactions Row (2 square buttons)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 25.0),
                child: SizedBox(
                  height: 120, // Fixed height for the 2 buttons
                  child: Row(
                    children: [
                      Expanded(
                        child: AspectRatio(
                          aspectRatio: 1.0, // 1:1 square ratio
                          child: _buildSmallButton(
                            icon: Icons.assessment,
                            label: 'Sales Report',
                            onTap: _onSalesReportTapped,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AspectRatio(
                          aspectRatio: 1.0, // 1:1 square ratio
                          child: _buildSmallButton(
                            icon: Icons.receipt_long,
                            label: 'Transactions',
                            onTap: _onTransactionsTapped,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _onBottomNavTapped(1),
        backgroundColor: const Color(0xFF148654),
        child: Image.asset(
          'assets/images/scanner.gif',
          width: 40,
          height: 40,
          errorBuilder: (context, error, stackTrace) {
            return const Icon(
              Icons.qr_code_scanner,
              color: Colors.white,
              size: 32,
            );
          },
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }

  Widget _buildProductsCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: _onProductsTapped,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            image: const DecorationImage(
              image: AssetImage('assets/images/productsIcons.png'),
              fit: BoxFit.cover,
            ),
          ),
          child: Container(
            padding: const EdgeInsets.all(20),
            alignment: Alignment.bottomCenter,
            child: const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text(
                'Products',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  shadows: [
                    Shadow(
                      offset: Offset(2, 2),
                      blurRadius: 4,
                      color: Colors.black45,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSmallButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: const Color(0xFF148654).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  size: 30,
                  color: const Color(0xFF148654),
                ),
              ),
              const SizedBox(height: 8),
              Flexible(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavigationBar() {
    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 8.0,
        color: Colors.white,
        child: SizedBox(
          height: 60,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              // Home button
              Expanded(
                child: IconButton(
                  icon: Icon(
                    Icons.home,
                    color: _selectedIndex == 0 
                        ? const Color(0xFF148654) 
                        : Colors.grey,
                    size: 28,
                  ),
                  onPressed: () => _onBottomNavTapped(0),
                ),
              ),
              
              // Spacer for center scanner button
              const Expanded(child: SizedBox()),
              
              // Profile button
              Expanded(
                child: IconButton(
                  icon: Icon(
                    Icons.person,
                    color: _selectedIndex == 2 
                        ? const Color(0xFF148654) 
                        : Colors.grey,
                    size: 28,
                  ),
                  onPressed: () => _onBottomNavTapped(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
