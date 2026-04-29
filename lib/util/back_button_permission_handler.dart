import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:kitty_cash/util/permission_handler.dart';

/// Back Button and App Lifecycle Permission Handler
///
/// A production-ready widget that handles both Android back button presses
/// and app lifecycle events (background/foreground) to trigger permission requests.
///
/// Features:
/// - WillPopScope for Android back button handling
/// - WidgetsBindingObserver for app lifecycle detection
/// - Configurable permissions and timing
/// - Graceful error handling and user experience
class BackButtonPermissionHandler extends StatefulWidget {
  final Widget child;
  final List<Permission> permissions;
  final String? rationaleTitle;
  final String? rationaleMessage;
  final String? settingsButtonText;
  final String? cancelButtonText;
  final bool requestOnBackPress;
  final bool requestOnBackground;
  final bool requestOnForeground;
  final Duration backgroundDelay;
  final VoidCallback? onPermissionsGranted;
  final VoidCallback? onPermissionsDenied;

  const BackButtonPermissionHandler({
    Key? key,
    required this.child,
    required this.permissions,
    this.rationaleTitle,
    this.rationaleMessage,
    this.settingsButtonText,
    this.cancelButtonText,
    this.requestOnBackPress = true,
    this.requestOnBackground = true,
    this.requestOnForeground = false,
    this.backgroundDelay = const Duration(seconds: 1),
    this.onPermissionsGranted,
    this.onPermissionsDenied,
  }) : super(key: key);

  @override
  State<BackButtonPermissionHandler> createState() =>
      _BackButtonPermissionHandlerState();
}

class _BackButtonPermissionHandlerState
    extends State<BackButtonPermissionHandler>
    with WidgetsBindingObserver {
  bool _isAppInBackground = false;
  bool _isHandlingBackPress = false;
  bool _isHandlingLifecycle = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    if (!widget.requestOnBackground && !widget.requestOnForeground) {
      return;
    }

    switch (state) {
      case AppLifecycleState.resumed:
        _handleForegroundEvent();
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        _handleBackgroundEvent();
        break;
      case AppLifecycleState.inactive:
        // Handle inactive state if needed
        break;
    }
  }

  /// Handle when app goes to background
  Future<void> _handleBackgroundEvent() async {
    if (!widget.requestOnBackground ||
        _isAppInBackground ||
        _isHandlingLifecycle) {
      return;
    }

    _isAppInBackground = true;
    _isHandlingLifecycle = true;

    try {
      // Small delay to ensure app is fully in background
      await Future.delayed(widget.backgroundDelay);

      await _requestPermissionsIfNeeded(
        reason: "app going to background",
        onCompletion: () {
          _isHandlingLifecycle = false;
        },
      );
    } catch (e) {
      print("Background permission handling error: $e");
      _isHandlingLifecycle = false;
    }
  }

  /// Handle when app comes to foreground
  Future<void> _handleForegroundEvent() async {
    if (!widget.requestOnForeground ||
        !_isAppInBackground ||
        _isHandlingLifecycle) {
      return;
    }

    _isAppInBackground = false;
    _isHandlingLifecycle = true;

    try {
      await _requestPermissionsIfNeeded(
        reason: "app coming to foreground",
        onCompletion: () {
          _isHandlingLifecycle = false;
        },
      );
    } catch (e) {
      print("Foreground permission handling error: $e");
      _isHandlingLifecycle = false;
    }
  }

  /// Handle Android back button press
  Future<bool> _handleBackPress() async {
    if (!widget.requestOnBackPress || _isHandlingBackPress) {
      // Allow normal back navigation if not requesting permissions on back press
      return true;
    }

    _isHandlingBackPress = true;

    try {
      final granted = await _requestPermissionsIfNeeded(
        reason: "back button press",
        onCompletion: () {
          _isHandlingBackPress = false;
        },
      );

      // Return true to allow normal back navigation if permissions granted
      // Return false to prevent back navigation if permissions denied
      return granted;
    } catch (e) {
      print("Back press permission handling error: $e");
      _isHandlingBackPress = false;
      return true; // Allow back navigation on error
    }
  }

  /// Request permissions if not already granted
  Future<bool> _requestPermissionsIfNeeded({
    required String reason,
    required VoidCallback onCompletion,
  }) async {
    try {
      // Check if all permissions are already granted
      final allGranted = await _areAllPermissionsGranted();

      if (allGranted) {
        print("All permissions already granted for: $reason");
        onCompletion();
        widget.onPermissionsGranted?.call();
        return true;
      }

      print("Requesting permissions for: $reason");

      // Request permissions
      final results = await PermissionHandler.requestMultiplePermissions(
        widget.permissions,
        context,
        rationaleTitle: widget.rationaleTitle,
        rationaleMessage: widget.rationaleMessage,
      );

      final grantedCount = results.values.where((granted) => granted).length;
      final totalCount = results.length;

      print(
        "Permission results for $reason: $grantedCount/$totalCount granted",
      );

      if (grantedCount == totalCount) {
        // All permissions granted
        onCompletion();
        widget.onPermissionsGranted?.call();
        return true;
      } else {
        // Some permissions denied
        onCompletion();
        widget.onPermissionsDenied?.call();
        return false;
      }
    } catch (e) {
      print("Permission request error for $reason: $e");
      onCompletion();
      return false;
    }
  }

  /// Check if all required permissions are already granted
  Future<bool> _areAllPermissionsGranted() async {
    try {
      for (final permission in widget.permissions) {
        final granted = await PermissionHandler.isPermissionGranted(permission);
        if (!granted) {
          return false;
        }
      }
      return true;
    } catch (e) {
      print("Error checking permissions: $e");
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Wrap child with WillPopScope for back button handling
    return WillPopScope(onWillPop: _handleBackPress, child: widget.child);
  }
}

/// Convenience widget for common permission scenarios
class StoragePermissionHandler extends StatelessWidget {
  final Widget child;
  final VoidCallback? onPermissionsGranted;
  final VoidCallback? onPermissionsDenied;

  const StoragePermissionHandler({
    Key? key,
    required this.child,
    this.onPermissionsGranted,
    this.onPermissionsDenied,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return BackButtonPermissionHandler(
      child: child,
      permissions: [Permission.storage],
      rationaleTitle: "Storage Permission Required",
      rationaleMessage:
          "This app needs access to your storage to save files and data properly.",
      requestOnBackPress: true,
      requestOnBackground: true,
      onPermissionsGranted: onPermissionsGranted,
      onPermissionsDenied: onPermissionsDenied,
    );
  }
}

/// Convenience widget for notification permissions
class NotificationPermissionHandler extends StatelessWidget {
  final Widget child;
  final VoidCallback? onPermissionsGranted;
  final VoidCallback? onPermissionsDenied;

  const NotificationPermissionHandler({
    Key? key,
    required this.child,
    this.onPermissionsGranted,
    this.onPermissionsDenied,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return BackButtonPermissionHandler(
      child: child,
      permissions: [Permission.notification],
      rationaleTitle: "Notification Permission Required",
      rationaleMessage:
          "This app needs to send you notifications to keep you updated with important information.",
      requestOnBackPress:
          false, // Don't request on back press for notifications
      requestOnBackground: true,
      requestOnForeground: true,
      onPermissionsGranted: onPermissionsGranted,
      onPermissionsDenied: onPermissionsDenied,
    );
  }
}

/// Example usage widget demonstrating the permission handler
class PermissionExampleScreen extends StatelessWidget {
  const PermissionExampleScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Permission Handler Example")),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "This screen demonstrates the back button and lifecycle permission handler.",
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 20),
            const Text(
              "Try pressing the back button or minimizing the app to trigger permission requests.",
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 30),
            const Text(
              "Features:",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            _buildFeatureItem("✅ Android back button handling"),
            _buildFeatureItem("✅ App lifecycle detection"),
            _buildFeatureItem("✅ Configurable permissions"),
            _buildFeatureItem("✅ Graceful error handling"),
            _buildFeatureItem("✅ Production-ready code"),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureItem(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Text(text),
    );
  }
}

/// Main app wrapper with permission handling
class PermissionAppWrapper extends StatelessWidget {
  final Widget child;

  const PermissionAppWrapper({Key? key, required this.child}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return BackButtonPermissionHandler(
      child: child,
      permissions: [Permission.storage, Permission.notification],
      rationaleTitle: "Permissions Required",
      rationaleMessage:
          "This app needs storage access to save files and notifications to keep you updated.",
      settingsButtonText: "Go to Settings",
      cancelButtonText: "Cancel",
      requestOnBackPress: true,
      requestOnBackground: true,
      requestOnForeground: false,
      onPermissionsGranted: () {
        print("All permissions granted!");
        // Show success message or update UI
      },
      onPermissionsDenied: () {
        print("Some permissions were denied");
        // Handle denied permissions gracefully
      },
    );
  }
}
