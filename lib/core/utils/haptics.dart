import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../services/local_db_service.dart';

/// Platform-appropriate subtle haptics for native tactile feedback.
class AppHaptics {
  /// The "Haptic feedback" switch in Accessibility settings.
  static bool get _wanted {
    try {
      return LocalDbService.instance.getUserProfile()?.hapticsEnabled ?? true;
    } catch (_) {
      return true; // Storage is not open yet.
    }
  }

  static bool get _supported =>
      _wanted &&
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);

  static void selection() {
    if (_supported) HapticFeedback.selectionClick();
  }

  static void light() {
    if (_supported) HapticFeedback.lightImpact();
  }

  static void success() {
    if (_supported) HapticFeedback.successNotification();
  }

  static void warning() {
    if (_supported) HapticFeedback.warningNotification();
  }

  static void medium() {
    if (_supported) HapticFeedback.mediumImpact();
  }
}
