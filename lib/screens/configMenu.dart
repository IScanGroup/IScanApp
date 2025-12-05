import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import '../services/app_settings_service.dart';
import '../services/auth_service.dart';
import '../models/app_settings.dart';
import '../models/auth.dart';
import '../utils/screen_security.dart';
import 'mainMenu.dart';
import 'login_screen.dart';

class ConfigMenuScreen extends StatefulWidget {
  const ConfigMenuScreen({super.key});

  @override
  State<ConfigMenuScreen> createState() => _ConfigMenuScreenState();
}

class _ConfigMenuScreenState extends State<ConfigMenuScreen> {
  String _storeName = 'Loading...';
  int _selectedIndex = 2; // Profile is selected (index 2)
  String? _coverPhotoPath;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadStoreName();
    _loadCoverPhoto();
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

  Future<void> _loadCoverPhoto() async {
    final prefs = await SharedPreferences.getInstance();
    final photoPath = prefs.getString('cover_photo_path');
    if (photoPath != null && mounted) {
      setState(() {
        _coverPhotoPath = photoPath;
      });
    }
  }

  Future<void> _pickCoverPhoto() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (image != null) {
        // Save to app directory
        final appDir = await getApplicationDocumentsDirectory();
        final fileName =
            'cover_photo_${DateTime.now().millisecondsSinceEpoch}.jpg';
        final savedImage = File('${appDir.path}/$fileName');
        await File(image.path).copy(savedImage.path);

        // Save path to shared preferences
        final prefs = await SharedPreferences.getInstance();

        // Delete old cover photo if exists
        if (_coverPhotoPath != null) {
          try {
            await File(_coverPhotoPath!).delete();
          } catch (e) {
            print('Error deleting old cover photo: $e');
          }
        }

        await prefs.setString('cover_photo_path', savedImage.path);

        if (mounted) {
          setState(() {
            _coverPhotoPath = savedImage.path;
          });

          _showTopNotification(
            'Cover photo updated successfully',
            type: 'success',
          );
        }
      }
    } catch (e) {
      if (mounted) {
        _showTopNotification('Error selecting photo: $e', type: 'error');
      }
    }
  }

  void _showEditStoreNameDialog() {
    final TextEditingController storeNameController = TextEditingController(
      text: _storeName,
    );

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Edit Store Name'),
          content: TextField(
            controller: storeNameController,
            decoration: const InputDecoration(
              labelText: 'Store Name',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _confirmSaveStoreName(storeNameController.text);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  void _confirmSaveStoreName(String newStoreName) {
    if (newStoreName.isEmpty || newStoreName == _storeName) {
      return;
    }

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Confirm Changes'),
          content: Text(
            'Change store name from "$_storeName" to "$newStoreName"?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(context);
                await _saveStoreName(newStoreName);
              },
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );
  }

  void _showTopNotification(String message, {String type = 'success'}) {
    final overlay = Overlay.of(context);

    Color backgroundColor;
    IconData icon;

    switch (type) {
      case 'success':
        backgroundColor = const Color(0xFF188654);
        icon = Icons.check_circle;
        break;
      case 'error':
        backgroundColor = Colors.red;
        icon = Icons.error;
        break;
      case 'info':
        backgroundColor = Colors.grey;
        icon = Icons.info_outline;
        break;
      default:
        backgroundColor = const Color(0xFF188654);
        icon = Icons.check_circle;
    }

    OverlayEntry? overlayEntry;
    overlayEntry = OverlayEntry(
      builder: (context) => _AnimatedNotification(
        message: message,
        icon: icon,
        backgroundColor: backgroundColor,
        onDismiss: () {
          overlayEntry?.remove();
        },
      ),
    );

    overlay.insert(overlayEntry);

    // Auto remove after 3 seconds
    Future.delayed(const Duration(seconds: 3), () {
      overlayEntry?.remove();
    });
  }

  Future<void> _saveStoreName(String newStoreName) async {
    try {
      final appSettingsService = AppSettingsService();
      final settings = await appSettingsService.getSettings();

      if (settings != null) {
        final updatedSettings = AppSettings(
          id: settings.id,
          storeName: newStoreName,
          isInitialized: settings.isInitialized,
        );

        await appSettingsService.update(updatedSettings);

        if (mounted) {
          setState(() {
            _storeName = newStoreName;
          });

          _showTopNotification(
            'Store name updated successfully',
            type: 'success',
          );
        }
      }
    } catch (e) {
      if (mounted) {
        _showTopNotification('Error updating store name: $e', type: 'error');
      }
    }
  }

  void _resetPassword() async {
    // Enable screen security for password dialog
    await ScreenSecurity.enable();

    final formKey = GlobalKey<FormState>();
    final TextEditingController currentPasswordController =
        TextEditingController();
    final TextEditingController newPasswordController = TextEditingController();
    final TextEditingController confirmPasswordController =
        TextEditingController();

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Reset Password'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: currentPasswordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Current Password',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.lock_outline),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter your current password';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: newPasswordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'New Password',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.lock),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter a new password';
                      }
                      if (value.length < 4) {
                        return 'Password must be at least 4 characters';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: confirmPasswordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Confirm New Password',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.lock),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please confirm your new password';
                      }
                      if (value != newPasswordController.text) {
                        return 'Passwords do not match';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                Navigator.pop(context);
                // Disable screen security when dialog closes
                await ScreenSecurity.disable();
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState?.validate() ?? false) {
                  await _handlePasswordReset(
                    currentPasswordController.text,
                    newPasswordController.text,
                  );
                  if (mounted) {
                    Navigator.pop(context);
                    // Disable screen security when dialog closes
                    await ScreenSecurity.disable();
                  }
                }
              },
              child: const Text('Reset Password'),
            ),
          ],
        );
      },
    ).then((_) async {
      // Ensure screen security is disabled when dialog is dismissed
      await ScreenSecurity.disable();
    });
  }

  Future<void> _handlePasswordReset(
    String currentPassword,
    String newPassword,
  ) async {
    try {
      final authService = AuthService();
      final auth = await authService.getAuth();

      if (auth == null) {
        _showTopNotification('Authentication error', type: 'error');
        return;
      }

      // Verify current password
      final currentHash = sha256
          .convert(utf8.encode(currentPassword))
          .toString();
      if (currentHash != auth.passwordHash) {
        _showTopNotification('Current password is incorrect', type: 'error');
        return;
      }

      // Update to new password
      final newHash = sha256.convert(utf8.encode(newPassword)).toString();
      final updatedAuth = Auth(
        id: auth.id,
        passwordHash: newHash,
        securityQuestion: auth.securityQuestion,
        securityAnswerHash: auth.securityAnswerHash,
        createdAt: auth.createdAt,
        updatedAt: DateTime.now().toIso8601String(),
      );

      await authService.update(updatedAuth);
      _showTopNotification('Password updated successfully', type: 'success');
    } catch (e) {
      _showTopNotification('Error updating password: $e', type: 'error');
    }
  }

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Logout'),
          content: const Text('Are you sure you want to logout?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _logout();
              },
              child: const Text('Logout'),
            ),
          ],
        );
      },
    );
  }

  void _logout() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false,
    );
  }

  void _onBottomNavTapped(int index) {
    if (index == 1) {
      // Scanner button (center)
      print('Scanner tapped');
      // TODO: Open scanner
      return;
    }

    if (index == 0) {
      // Home - navigate back to main menu with fade transition
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) =>
              const MainMenuScreen(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
          transitionDuration: const Duration(milliseconds: 300),
        ),
      );
    } else {
      setState(() {
        _selectedIndex = index;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF188654),
        automaticallyImplyLeading: false,
        title: const Center(
          child: Text(
            'Profile',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Cover Photo Section
              GestureDetector(
                onTap: _pickCoverPhoto,
                child: Stack(
                  children: [
                    Container(
                      width: double.infinity,
                      height: 200,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        image: _coverPhotoPath != null
                            ? DecorationImage(
                                image: FileImage(File(_coverPhotoPath!)),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: _coverPhotoPath == null
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.add_photo_alternate,
                                    size: 50,
                                    color: Colors.grey[600],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Tap to add cover photo',
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : null,
                    ),
                    if (_coverPhotoPath != null)
                      Positioned(
                        bottom: 8,
                        right: 8,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          padding: const EdgeInsets.all(8),
                          child: const Icon(
                            Icons.edit,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Store Name Section
                    const Padding(
                      padding: EdgeInsets.only(left: 8, top: 8, bottom: 4),
                      child: Text(
                        'Store Name',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _showEditStoreNameDialog,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 8,
                        ),
                        alignment: Alignment.centerLeft,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _storeName,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.edit,
                            color: Color(0xFF188654),
                            size: 24,
                          ),
                        ],
                      ),
                    ),

                    // Divider Line
                    const Divider(thickness: 1, color: Colors.grey),
                    const SizedBox(height: 8),

                    // Reset Password Option
                    TextButton(
                      onPressed: _resetPassword,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 8,
                        ),
                        alignment: Alignment.centerLeft,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.settings,
                            color: Color(0xFF188654),
                            size: 28,
                          ),
                          const SizedBox(width: 16),
                          const Text(
                            'Reset Password',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w500,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Logout Option
                    TextButton(
                      onPressed: _confirmLogout,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 8,
                        ),
                        alignment: Alignment.centerLeft,
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.logout, color: Colors.red, size: 28),
                          const SizedBox(width: 16),
                          const Text(
                            'Logout',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w500,
                              color: Colors.red,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF188654).withOpacity(0.5),
              blurRadius: 20,
              spreadRadius: 5,
            ),
          ],
        ),
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
          ),
          child: FloatingActionButton(
            onPressed: () => _onBottomNavTapped(1),
            backgroundColor: const Color(0xFF188654),
            elevation: 0,
            shape: const CircleBorder(),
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
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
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
                        ? const Color(0xFF188654)
                        : Colors.grey,
                    size: 28,
                  ),
                  onPressed: () => _onBottomNavTapped(0),
                ),
              ),

              // Spacer for center scanner button
              const Expanded(child: SizedBox()),

              // Profile button (active)
              Expanded(
                child: IconButton(
                  icon: Icon(
                    Icons.person,
                    color: _selectedIndex == 2
                        ? const Color(0xFF188654)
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

// Animated Notification Widget
class _AnimatedNotification extends StatefulWidget {
  final String message;
  final IconData icon;
  final Color backgroundColor;
  final VoidCallback onDismiss;

  const _AnimatedNotification({
    required this.message,
    required this.icon,
    required this.backgroundColor,
    required this.onDismiss,
  });

  @override
  State<_AnimatedNotification> createState() => _AnimatedNotificationState();
}

class _AnimatedNotificationState extends State<_AnimatedNotification>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    // Bounce in effect
    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.0,
          end: 1.1,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.1,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 50,
      ),
    ]).animate(_controller);

    _opacityAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));

    _controller.forward();

    // Start bounce out animation after 2.5 seconds
    Future.delayed(const Duration(milliseconds: 2500), () {
      if (mounted) {
        _bounceOut();
      }
    });
  }

  void _bounceOut() {
    _controller.reverse().then((_) {
      widget.onDismiss();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 170,
      left: 16,
      right: 16,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Opacity(
            opacity: _opacityAnimation.value,
            child: Transform.scale(
              scale: _scaleAnimation.value,
              child: Material(
                color: Colors.transparent,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: widget.backgroundColor,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(widget.icon, color: Colors.white, size: 20),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          widget.message,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
