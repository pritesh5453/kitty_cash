import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

/// Permission Handler Utility Class
///
/// A production-ready utility class for handling runtime permissions in Flutter.
/// Provides methods for checking, requesting, and managing permissions with proper error handling.
class PermissionHandler {
  /// Request a specific permission with user-friendly handling
  ///
  /// Returns true if permission is granted, false otherwise
  static Future<bool> requestPermission(
    Permission permission,
    BuildContext context, {
    String? rationaleTitle,
    String? rationaleMessage,
    String? settingsButtonText = "Settings",
    String? cancelButtonText = "Cancel",
  }) async {
    try {
      // Check current permission status
      final status = await permission.status;

      // If already granted, return true
      if (status.isGranted) {
        return true;
      }

      // If permanently denied, show settings dialog
      if (status.isPermanentlyDenied) {
        return await _showSettingsDialog(
          context,
          permission: permission,
          title: rationaleTitle ?? "Permission Required",
          message:
              rationaleMessage ??
              "This permission is required for the app to function properly. "
                  "Please enable it in your device settings.",
          settingsButtonText: settingsButtonText ?? "Settings",
          cancelButtonText: cancelButtonText ?? "Cancel",
        );
      }

      // If denied but not permanently, request permission
      if (status.isDenied) {
        final result = await permission.request();

        // Handle the result
        if (result.isGranted) {
          return true;
        } else if (result.isPermanentlyDenied) {
          // User denied and checked "Don't ask again"
          return await _showSettingsDialog(
            context,
            permission: permission,
            title: rationaleTitle ?? "Permission Required",
            message:
                rationaleMessage ??
                "You've denied this permission. Please enable it in settings "
                    "to continue using this feature.",
            settingsButtonText: settingsButtonText ?? "Settings",
            cancelButtonText: cancelButtonText ?? "Cancel",
          );
        }
      }

      return false;
    } catch (e) {
      // Log error for debugging
      print("Permission request error: $e");
      return false;
    }
  }

  /// Check if a permission is currently granted
  static Future<bool> isPermissionGranted(Permission permission) async {
    try {
      final status = await permission.status;
      return status.isGranted;
    } catch (e) {
      print("Permission check error: $e");
      return false;
    }
  }

  /// Open app settings to allow user to manually enable permissions
  static Future<void> openAppSettings() async {
    try {
      // Use the permission_handler package's openAppSettings function
      await openAppSettings();
    } catch (e) {
      print("Failed to open app settings: $e");
    }
  }

  /// Show a dialog asking user to go to settings
  static Future<bool> _showSettingsDialog(
    BuildContext context, {
    required Permission permission,
    required String title,
    required String message,
    required String settingsButtonText,
    required String cancelButtonText,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false, // Prevent dismissing by tapping outside
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.security, color: Colors.blue),
              const SizedBox(width: 10),
              Text(title),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(message),
              const SizedBox(height: 16),
              Text(
                "Without this permission, some features may not work properly.",
                style: TextStyle(color: Colors.grey[700], fontSize: 12),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: Text(
                cancelButtonText,
                style: const TextStyle(color: Colors.grey),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop(true);
                await openAppSettings();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
              ),
              child: Text(settingsButtonText),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }

  /// Request multiple permissions at once
  static Future<Map<Permission, bool>> requestMultiplePermissions(
    List<Permission> permissions,
    BuildContext context, {
    String? rationaleTitle,
    String? rationaleMessage,
  }) async {
    Map<Permission, bool> results = {};

    for (final permission in permissions) {
      final granted = await requestPermission(
        permission,
        context,
        rationaleTitle: rationaleTitle,
        rationaleMessage: rationaleMessage,
      );
      results[permission] = granted;

      // If one critical permission is denied, you might want to stop
      // This is optional based on your app's requirements
      if (!granted) {
        break;
      }
    }

    return results;
  }

  /// Get user-friendly permission name for display
  static String getPermissionName(Permission permission) {
    switch (permission) {
      case Permission.storage:
        return "Storage";
      case Permission.notification:
        return "Notifications";
      case Permission.camera:
        return "Camera";
      case Permission.photos:
        return "Photos";
      case Permission.mediaLibrary:
        return "Media Library";
      case Permission.microphone:
        return "Microphone";
      case Permission.location:
        return "Location";
      case Permission.contacts:
        return "Contacts";
      case Permission.sms:
        return "SMS";
      case Permission.phone:
        return "Phone";
      case Permission.sensors:
        return "Sensors";
      case Permission.reminders:
        return "Reminders";
      case Permission.calendar:
        return "Calendar";
      case Permission.ignoreBatteryOptimizations:
        return "Battery Optimizations";
      case Permission.accessMediaLocation:
        return "Media Location";
      case Permission.activityRecognition:
        return "Activity Recognition";
      case Permission.appTrackingTransparency:
        return "App Tracking";
      case Permission.audio:
        return "Audio";
      case Permission.bluetooth:
        return "Bluetooth";
      case Permission.criticalAlerts:
        return "Critical Alerts";
      case Permission.speech:
        return "Speech Recognition";
      case Permission.unknown:
        return "Unknown";
      default:
        return "Permission";
    }
  }
}
