import 'package:flutter/services.dart';

class NativeBridge {
  static const MethodChannel _channel =
      MethodChannel('com.reelsblocker.app/blocker');

  static Future<bool> isAccessibilityEnabled() async {
    try {
      return await _channel.invokeMethod('isAccessibilityEnabled');
    } catch (e) {
      return false;
    }
  }

  static Future<void> openAccessibilitySettings() async {
    try {
      await _channel.invokeMethod('openAccessibilitySettings');
    } catch (_) {}
  }

  static Future<bool> isOverlayPermissionGranted() async {
    try {
      return await _channel.invokeMethod('isOverlayPermissionGranted');
    } catch (e) {
      return false;
    }
  }

  static Future<void> openOverlaySettings() async {
    try {
      await _channel.invokeMethod('openOverlaySettings');
    } catch (_) {}
  }

  static Future<bool> enableBlocking() async {
    try {
      return await _channel.invokeMethod('enableBlocking');
    } catch (e) {
      return false;
    }
  }

  static Future<bool> disableBlocking() async {
    try {
      return await _channel.invokeMethod('disableBlocking');
    } catch (e) {
      return false;
    }
  }

  static Future<bool> isBlockingActive() async {
    try {
      return await _channel.invokeMethod('isBlockingActive');
    } catch (e) {
      return false;
    }
  }
}