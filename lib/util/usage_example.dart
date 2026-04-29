import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:kitty_cash/util/back_button_permission_handler.dart';
import 'package:kitty_cash/util/permission_handler.dart';

/// Example implementation showing how to use the permission handler
/// in your main app structure

class PermissionAppExample extends StatelessWidget {
  const PermissionAppExample({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Wrap your entire app with the permission handler
    return PermissionAppWrapper(
      child: MaterialApp(
        title: 'Permission Handler Demo',
        theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true),
        home: const PermissionExampleScreen(),
      ),
    );
  }
}

/// Example of how to use the permission handler in an existing app
class ExistingAppWithPermissions extends StatelessWidget {
  final Widget homeScreen;

  const ExistingAppWithPermissions({Key? key, required this.homeScreen})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    return BackButtonPermissionHandler(
      child: MaterialApp(
        title: 'My App with Permissions',
        theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true),
        home: homeScreen,
      ),
      permissions: [Permission.storage, Permission.notification],
      rationaleTitle: "App Permissions Required",
      rationaleMessage:
          "This app needs access to storage for saving files and notifications for important updates.",
      requestOnBackPress: true,
      requestOnBackground: true,
      requestOnForeground: false,
      onPermissionsGranted: () {
        // Handle successful permission grant
        print("All permissions granted successfully!");

        // You can show a success message or update your app state
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Permissions granted successfully!"),
            backgroundColor: Colors.green,
          ),
        );
      },
      onPermissionsDenied: () {
        // Handle permission denial gracefully
        print("Some permissions were denied");

        // You can show a warning message or limit functionality
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Some features may not work without permissions."),
            backgroundColor: Colors.orange,
          ),
        );
      },
    );
  }
}

/// Example of using the permission handler in a specific screen
class ScreenWithPermissionHandling extends StatelessWidget {
  const ScreenWithPermissionHandling({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return BackButtonPermissionHandler(
      child: Scaffold(
        appBar: AppBar(title: const Text("Screen with Permission Handling")),
        body: const Center(
          child: Text("This screen has permission handling enabled"),
        ),
      ),
      permissions: [Permission.storage],
      rationaleTitle: "Storage Access Needed",
      rationaleMessage:
          "This screen needs access to your storage to save files.",
      requestOnBackPress: true,
      requestOnBackground: false, // Don't request on background for this screen
      requestOnForeground: false,
      onPermissionsGranted: () {
        print("Storage permission granted for this screen");
      },
      onPermissionsDenied: () {
        print("Storage permission denied for this screen");
      },
    );
  }
}

/// Example of manual permission checking and requesting
class ManualPermissionExample extends StatefulWidget {
  const ManualPermissionExample({Key? key}) : super(key: key);

  @override
  State<ManualPermissionExample> createState() =>
      _ManualPermissionExampleState();
}

class _ManualPermissionExampleState extends State<ManualPermissionExample> {
  bool _storageGranted = false;
  bool _notificationGranted = false;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    final storageGranted = await PermissionHandler.isPermissionGranted(
      Permission.storage,
    );
    final notificationGranted = await PermissionHandler.isPermissionGranted(
      Permission.notification,
    );

    setState(() {
      _storageGranted = storageGranted;
      _notificationGranted = notificationGranted;
    });
  }

  Future<void> _requestStoragePermission() async {
    final granted = await PermissionHandler.requestPermission(
      Permission.storage,
      context,
      rationaleTitle: "Storage Permission",
      rationaleMessage: "This app needs access to storage to save files.",
    );

    if (granted) {
      setState(() {
        _storageGranted = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Storage permission granted!"),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Storage permission denied."),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _requestNotificationPermission() async {
    final granted = await PermissionHandler.requestPermission(
      Permission.notification,
      context,
      rationaleTitle: "Notification Permission",
      rationaleMessage: "This app needs to send you notifications.",
    );

    if (granted) {
      setState(() {
        _notificationGranted = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Notification permission granted!"),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Notification permission denied."),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Manual Permission Example")),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Current Permission Status:",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            _buildPermissionStatus("Storage", _storageGranted),
            _buildPermissionStatus("Notifications", _notificationGranted),
            const SizedBox(height: 30),
            const Text(
              "Request Permissions:",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: _requestStoragePermission,
              child: const Text("Request Storage Permission"),
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: _requestNotificationPermission,
              child: const Text("Request Notification Permission"),
            ),
            const SizedBox(height: 20),
            TextButton(
              onPressed: _checkPermissions,
              child: const Text("Refresh Permission Status"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPermissionStatus(String permissionName, bool granted) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Icon(
            granted ? Icons.check_circle : Icons.cancel,
            color: granted ? Colors.green : Colors.red,
          ),
          const SizedBox(width: 8),
          Text(
            "$permissionName: ${granted ? 'Granted' : 'Denied'}",
            style: TextStyle(
              color: granted ? Colors.green : Colors.red,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

/// Example of using the convenience widgets
class ConvenienceWidgetsExample extends StatelessWidget {
  const ConvenienceWidgetsExample({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Convenience Widgets Demo',
      theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true),
      home: const StoragePermissionHandler(
        child: NotificationPermissionHandler(child: MainScreen()),
      ),
    );
  }
}

class MainScreen extends StatelessWidget {
  const MainScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Convenience Widgets Example")),
      body: const Center(
        child: Text("This screen uses convenience permission handlers"),
      ),
    );
  }
}

/// Example of production-ready implementation with error handling
class ProductionPermissionApp extends StatelessWidget {
  const ProductionPermissionApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Production App',
      theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true),
      home: const ProductionMainScreen(),
    );
  }
}

class ProductionMainScreen extends StatelessWidget {
  const ProductionMainScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return BackButtonPermissionHandler(
      child: Scaffold(
        appBar: AppBar(title: const Text("Production App")),
        body: const Center(child: Text("Production-ready permission handling")),
      ),
      permissions: [
        Permission.storage,
        Permission.notification,
        Permission.camera,
      ],
      rationaleTitle: "Required Permissions",
      rationaleMessage:
          "This app requires permissions to provide the best experience. "
          "Storage access is needed for saving files, notifications for updates, "
          "and camera for scanning features.",
      settingsButtonText: "Open Settings",
      cancelButtonText: "Cancel",
      requestOnBackPress: true,
      requestOnBackground: true,
      requestOnForeground: false,
      backgroundDelay: const Duration(seconds: 2),
      onPermissionsGranted: () {
        // Production logging
        print("[PRODUCTION] All permissions granted successfully");

        // Update app state
        // Provider.of<AppState>(context, listen: false).setPermissionsGranted(true);

        // Show subtle success indicator
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Permissions configured successfully"),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      },
      onPermissionsDenied: () {
        // Production logging
        print("[PRODUCTION] Some permissions were denied");

        // Update app state
        // Provider.of<AppState>(context, listen: false).setPermissionsGranted(false);

        // Show warning without being too intrusive
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Some features may be limited without permissions"),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 3),
          ),
        );
      },
    );
  }
}
