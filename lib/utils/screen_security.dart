import 'dart:io';
import 'package:flutter/material.dart';
import 'package:screen_protector/screen_protector.dart';

/// Utility class for managing screen security (blocking screenshots and screen recording)
class ScreenSecurity {
  /// Enable screen security to block screenshots and screen recording
  /// 
  /// On Android: Uses FLAG_SECURE to completely block screenshots and screen recording
  /// On iOS: Prevents screenshots and blurs content in app switcher
  static Future<void> enable() async {
    try {
      await ScreenProtector.protectDataLeakageOn();
      debugPrint('✓ Screen security ENABLED - Screenshots and screen recording blocked');
    } catch (e) {
      debugPrint('✗ Error enabling screen security: $e');
    }
  }

  /// Disable screen security to allow screenshots and screen recording
  static Future<void> disable() async {
    try {
      await ScreenProtector.protectDataLeakageOff();
      debugPrint('✓ Screen security DISABLED - Screenshots allowed');
    } catch (e) {
      debugPrint('✗ Error disabling screen security: $e');
    }
  }
}
