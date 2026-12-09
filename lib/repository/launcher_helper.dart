import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../ads/ad_manager.dart';

/// Helper to communicate with native launcher methods on 'zuppe/launcher'.
class LauncherHelper {
  static const MethodChannel _channel = MethodChannel('zuppe/launcher');

  /// Checks if this app is currently set as the default launcher.
  static Future<bool> isDefaultLauncher() async {
    try {
      final bool? result = await _channel.invokeMethod<bool>('isDefaultLauncher');
      return result ?? false;
    } catch (e) {
      debugPrint('LauncherHelper.isDefaultLauncher error: $e');
      return false;
    }
  }

  /// Requests the user to set this app as the default launcher.
  /// Launches Android's default launcher picker (ROLE_HOME / Settings).
  /// If set as default, native code automatically launches HomeActivity.
  static Future<bool> requestDefaultLauncher() async {
    try {
      AdManager.instance.suppressNextResume();
      final bool? result =
          await _channel.invokeMethod<bool>('installLauncherThenRequestDefault');
      return result ?? false;
    } catch (e) {
      debugPrint('LauncherHelper.requestDefaultLauncher error: $e');
      return false;
    }
  }

  /// Opens the native HomeActivity launcher.
  static Future<bool> openLauncher() async {
    try {
      AdManager.instance.suppressNextResume();
      final bool? result = await _channel.invokeMethod<bool>('openLauncher');
      return result ?? false;
    } catch (e) {
      debugPrint('LauncherHelper.openLauncher error: $e');
      return false;
    }
  }
}
