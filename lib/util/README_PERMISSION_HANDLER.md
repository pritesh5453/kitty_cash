# Back Button & App Lifecycle Permission Handler

A production-ready Flutter solution for handling runtime permissions when the user presses the back button or when the app goes to the background.

## Features

✅ **Android Back Button Handling** - Uses `WillPopScope` to intercept back button presses  
✅ **App Lifecycle Detection** - Uses `WidgetsBindingObserver` to detect background/foreground events  
✅ **Configurable Permissions** - Request any combination of runtime permissions  
✅ **Graceful Error Handling** - Handles all edge cases and provides user-friendly messages  
✅ **Production Ready** - Includes error handling, logging, and best practices  
✅ **Customizable UI** - Fully customizable dialogs and messages  

## Installation

1. Add the dependency to your `pubspec.yaml`:

```yaml
dependencies:
  permission_handler: ^12.0.1
```

2. Run `flutter pub get`

3. Import the required files:

```dart
import 'package:kitty_cash/util/back_button_permission_handler.dart';
import 'package:kitty_cash/util/permission_handler.dart';
```

## Quick Start

### 1. Wrap Your App with Permission Handler

```dart
import 'package:flutter/material.dart';
import 'package:kitty_cash/util/back_button_permission_handler.dart';

void main() {
  runApp(
    PermissionAppWrapper(
      child: MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'My App',
      home: HomeScreen(),
    );
  }
}
```

### 2. Configure Permissions

```dart
BackButtonPermissionHandler(
  child: MyApp(),
  permissions: [
    Permission.storage,
    Permission.notification,
  ],
  rationaleTitle: "Permissions Required",
  rationaleMessage: "This app needs permissions to function properly.",
  requestOnBackPress: true,
  requestOnBackground: true,
  requestOnForeground: false,
  onPermissionsGranted: () {
    print("All permissions granted!");
  },
  onPermissionsDenied: () {
    print("Some permissions were denied");
  },
)
```

## Usage Examples

### Example 1: Basic Usage with Storage Permission

```dart
BackButtonPermissionHandler(
  child: Scaffold(
    appBar: AppBar(title: Text("Home")),
    body: Center(child: Text("Hello World")),
  ),
  permissions: [Permission.storage],
  rationaleTitle: "Storage Access Needed",
  rationaleMessage: "This app needs access to storage to save files.",
  requestOnBackPress: true,
  requestOnBackground: true,
)
```

### Example 2: Multiple Permissions with Custom Messages

```dart
BackButtonPermissionHandler(
  child: MyApp(),
  permissions: [
    Permission.storage,
    Permission.notification,
    Permission.camera,
  ],
  rationaleTitle: "Required Permissions",
  rationaleMessage: "This app requires storage access for saving files, "
      "notifications for updates, and camera for scanning features.",
  settingsButtonText: "Open Settings",
  cancelButtonText: "Cancel",
  requestOnBackPress: true,
  requestOnBackground: true,
  requestOnForeground: false,
  backgroundDelay: Duration(seconds: 2),
  onPermissionsGranted: () {
    // Update app state or show success message
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Permissions configured successfully")),
    );
  },
  onPermissionsDenied: () {
    // Handle denied permissions gracefully
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Some features may be limited")),
    );
  },
)
```

### Example 3: Using Convenience Widgets

```dart
// For storage permission only
StoragePermissionHandler(
  child: MyApp(),
  onPermissionsGranted: () {
    print("Storage permission granted");
  },
)

// For notification permission only
NotificationPermissionHandler(
  child: MyApp(),
  onPermissionsGranted: () {
    print("Notification permission granted");
  },
)
```

### Example 4: Manual Permission Handling

```dart
class ManualPermissionExample extends StatefulWidget {
  @override
  _ManualPermissionExampleState createState() => _ManualPermissionExampleState();
}

class _ManualPermissionExampleState extends State<ManualPermissionExample> {
  bool _storageGranted = false;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    final granted = await PermissionHandler.isPermissionGranted(Permission.storage);
    setState(() {
      _storageGranted = granted;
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
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Manual Permission Example")),
      body: Column(
        children: [
          Text("Storage Permission: ${_storageGranted ? 'Granted' : 'Denied'}"),
          ElevatedButton(
            onPressed: _requestStoragePermission,
            child: Text("Request Storage Permission"),
          ),
        ],
      ),
    );
  }
}
```

## Configuration Options

### BackButtonPermissionHandler Parameters

| Parameter | Type | Default | Description |
|-----------|------|---------|-------------|
| `child` | `Widget` | Required | The widget to wrap |
| `permissions` | `List<Permission>` | Required | List of permissions to request |
| `rationaleTitle` | `String?` | "Permission Required" | Title for the permission dialog |
| `rationaleMessage` | `String?` | Default message | Message explaining why permission is needed |
| `settingsButtonText` | `String?` | "Settings" | Text for the settings button |
| `cancelButtonText` | `String?` | "Cancel" | Text for the cancel button |
| `requestOnBackPress` | `bool` | `true` | Whether to request permission on back button press |
| `requestOnBackground` | `bool` | `true` | Whether to request permission when app goes to background |
| `requestOnForeground` | `bool` | `false` | Whether to request permission when app comes to foreground |
| `backgroundDelay` | `Duration` | 1 second | Delay before requesting permission on background |
| `onPermissionsGranted` | `VoidCallback?` | null | Callback when all permissions are granted |
| `onPermissionsDenied` | `VoidCallback?` | null | Callback when some permissions are denied |

## Best Practices

### 1. Choose Appropriate Permissions

Only request permissions that are essential for your app's functionality. Common permissions:

- `Permission.storage` - For saving files and data
- `Permission.notification` - For sending notifications
- `Permission.camera` - For camera access
- `Permission.location` - For location services

### 2. Provide Clear Rationale

Always explain why you need the permission:

```dart
rationaleMessage: "This app needs storage access to save your documents and "
    "photos securely. Without this permission, you won't be able to save files."
```

### 3. Handle Permission Denial Gracefully

Don't block the user completely if they deny permissions. Instead, limit functionality:

```dart
onPermissionsDenied: () {
  // Show a warning but allow app to continue
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text("Some features may be limited without permissions"),
      backgroundColor: Colors.orange,
      duration: Duration(seconds: 3),
    ),
  );
}
```

### 4. Use Appropriate Timing

- `requestOnBackPress: true` - Good for critical permissions
- `requestOnBackground: true` - Good for non-intrusive permission requests
- `requestOnForeground: false` - Usually not needed unless specific use case

### 5. Test All Scenarios

Test your implementation with:
- Permissions already granted
- User grants permission on first request
- User denies permission on first request
- User denies and selects "Don't ask again"
- App going to background and returning

## Error Handling

The permission handler includes comprehensive error handling:

```dart
try {
  final granted = await PermissionHandler.requestPermission(
    Permission.storage,
    context,
  );
} catch (e) {
  print("Permission request error: $e");
  // Handle error appropriately
}
```

## Android Configuration

Add these permissions to your `AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE"/>
<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE"/>
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
<uses-permission android:name="android.permission.CAMERA"/>
```

## iOS Configuration

Add these to your `Info.plist`:

```xml
<key>NSPhotoLibraryUsageDescription</key>
<string>This app needs access to your photos to save files.</string>

<key>NSCameraUsageDescription</key>
<string>This app needs camera access to scan QR codes.</string>

<key>NSPhotoLibraryAddUsageDescription</key>
<string>This app needs permission to save photos to your library.</string>
```

## Troubleshooting

### Issue: Permission dialog doesn't appear

**Solution:** Ensure you're requesting the permission correctly and that the user hasn't already denied it permanently.

### Issue: App crashes on permission request

**Solution:** Make sure you've added the necessary permissions to `AndroidManifest.xml` and `Info.plist`.

### Issue: Permission is always denied

**Solution:** Check if the user has permanently denied the permission. If so, direct them to app settings.

### Issue: Back button doesn't work as expected

**Solution:** Ensure `requestOnBackPress` is set to `true` and that you're handling the return value correctly.

## Advanced Usage

### Combining with State Management

```dart
class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<PermissionState>(
      builder: (context, permissionState, child) {
        return BackButtonPermissionHandler(
          child: MaterialApp(
            title: 'My App',
            home: HomeScreen(),
          ),
          permissions: [Permission.storage],
          onPermissionsGranted: () {
            permissionState.setGranted(true);
          },
          onPermissionsDenied: () {
            permissionState.setGranted(false);
          },
        );
      },
    );
  }
}
```

### Conditional Permission Requests

```dart
BackButtonPermissionHandler(
  child: MyApp(),
  permissions: Platform.isAndroid 
    ? [Permission.storage, Permission.notification]
    : [Permission.photos], // iOS specific
  rationaleTitle: Platform.isAndroid 
    ? "Android Permissions Required"
    : "iOS Permissions Required",
)
```

## Complete Example

```dart
import 'package:flutter/material.dart';
import 'package:kitty_cash/util/back_button_permission_handler.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BackButtonPermissionHandler(
      child: MaterialApp(
        title: 'Permission Handler Demo',
        theme: ThemeData(primarySwatch: Colors.blue),
        home: HomeScreen(),
      ),
      permissions: [
        Permission.storage,
        Permission.notification,
      ],
      rationaleTitle: "App Permissions Required",
      rationaleMessage: "This app needs storage access to save files and "
          "notifications to keep you updated with important information.",
      requestOnBackPress: true,
      requestOnBackground: true,
      requestOnForeground: false,
      onPermissionsGranted: () {
        print("All permissions granted!");
      },
      onPermissionsDenied: () {
        print("Some permissions were denied");
      },
    );
  }
}

class HomeScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Home")),
      body: Center(child: Text("Hello World")),
    );
  }
}
```

## Support

For issues, questions, or contributions, please check the project repository or contact the development team.

## License

This code is part of the Kitty Cash application and is proprietary.