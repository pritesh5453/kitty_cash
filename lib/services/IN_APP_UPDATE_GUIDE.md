# In-App Update System - Complete Implementation Guide

## 📋 Overview

This guide provides a complete implementation of an in-app update system for your Flutter application without using Google Play Store. The system allows you to host APK files on your own server and notify users about updates directly within the app.

## 🎯 Features

- ✅ Automatic version checking against server
- ✅ Beautiful update dialog with custom UI
- ✅ Force update option (user cannot skip)
- ✅ Skip version functionality (remembers user's choice)
- ✅ Rate limiting (checks only once per 24 hours by default)
- ✅ Download APK directly in app (Android)
- ✅ Open download link in browser
- ✅ Comprehensive error handling
- ✅ Progress tracking for downloads

## 📦 Dependencies Added

```yaml
dependencies:
  package_info_plus: ^8.0.0      # Get current app version
  device_info_plus: ^10.1.0      # Get device information
  path_provider: ^2.1.1          # Get storage paths
  # Already existing:
  http: ^0.13.6                  # HTTP requests
  dio: ^5.9.1                    # Advanced HTTP with progress
  url_launcher: ^6.2.0           # Open URLs
  permission_handler: ^12.0.1    # Handle permissions
  shared_preferences: ^2.5.4     # Store local data
```

## 🚀 Installation Steps

### 1. Update Dependencies
```bash
flutter pub get
```

### 2. Configure Server URL

Update the URL in `lib/util/update_constants.dart`:

```dart
static const String versionJsonUrl = 'https://yourwebsite.com/app/version.json';
```

### 3. Android Configuration

The AndroidManifest.xml has been updated with necessary permissions:
- `REQUEST_INSTALL_PACKAGES` - Allow installing APKs
- `READ_EXTERNAL_STORAGE` - Read files (Android 12 and below)
- `WRITE_EXTERNAL_STORAGE` - Write files (Android 12 and below)

### 4. Update Your App Version

In `pubspec.yaml`, update the version number:

```yaml
version: 1.0.0+1  # The +1 is the build number (version code)
```

For each new release, increment the build number:
```yaml
version: 1.0.1+2  # Version 2
version: 1.0.2+3  # Version 3
# etc.
```

## 🖥️ Server Setup

### Directory Structure

```
your-website.com/
└── app/
    ├── version.json              # Update information
    ├── app-release.apk           # Version 1
    ├── app-release-v2.apk        # Version 2
    ├── app-release-v3.apk        # Version 3
    ├── release-notes-v2.md       # Optional: Release notes
    └── release-notes-v3.md       # Optional: Release notes
```

### version.json Format

```json
{
  "version": 2,
  "apk_url": "https://yourwebsite.com/app/app-release-v2.apk",
  "message": "What's New in Version 2.0:\n\n• Bug fixes and performance improvements\n• Enhanced security features\n• Improved user interface\n• New payment methods added",
  "force_update": false,
  "release_notes": "https://yourwebsite.com/app/release-notes-v2.md",
  "min_sdk_version": 21,
  "file_size_mb": 45.2,
  "checksum": "sha256_hash_of_apk_file"
}
```

### Fields Explanation

- **version** (required): Integer version code. Must be higher than current app's build number.
- **apk_url** (required): Full URL to download the APK file.
- **message** (required): Message to display to users about the update.
- **force_update** (optional): Boolean. If true, user cannot skip the update.
- **release_notes** (optional): URL to detailed release notes.
- **min_sdk_version** (optional): Minimum Android SDK version required.
- **file_size_mb** (optional): APK file size in MB (for display purposes).
- **checksum** (optional): SHA256 hash for APK verification (security).

## 🔒 Security Best Practices

### 1. Use HTTPS
Always serve your APK and version.json over HTTPS to prevent man-in-the-middle attacks.

### 2. APK Signature Verification
Consider implementing APK signature verification:

```dart
Future<bool> verifyApkSignature(String filePath, String expectedHash) async {
  // Implement SHA256 verification
  // Compare downloaded file hash with expected hash
  return true;
}
```

### 3. Secure Your Server
- Use CDN with DDoS protection
- Implement rate limiting
- Use signed URLs or tokens for APK downloads
- Monitor download statistics

### 4. App Integrity
- Sign your APKs with a secure keystore
- Keep your signing key safe
- Use the same key for all updates (or handle key rotation)

## 🌐 Hosting Recommendations

### Option 1: Your Own Server (Recommended for Control)

**Pros:**
- Full control over files and URLs
- No third-party dependencies
- Can implement custom authentication

**Cons:**
- Requires server maintenance
- Need to handle bandwidth costs
- Responsible for security

**Setup:**
```bash
# Example using Nginx
sudo apt update
sudo apt install nginx

# Configure Nginx
sudo nano /etc/nginx/sites-available/your-domain

# Add configuration:
server {
    listen 80;
    server_name yourwebsite.com;
    
    location /app/ {
        alias /var/www/your-website/app/;
        autoindex off;
        add_header Cache-Control "no-cache";
    }
}

# Enable HTTPS with Let's Encrypt
sudo apt install certbot python3-certbot-nginx
sudo certbot --nginx -d yourwebsite.com
```

### Option 2: Cloud Storage (Recommended for Scalability)

#### AWS S3 + CloudFront
```bash
# Upload files to S3
aws s3 cp app-release.apk s3://your-bucket/app/app-release.apk
aws s3 cp version.json s3://your-bucket/app/version.json

# Set proper permissions and CORS
# Configure CloudFront distribution
```

**Benefits:**
- Highly scalable
- Global CDN
- Pay only for what you use
- Built-in redundancy

#### Google Cloud Storage
```bash
# Upload files
gsutil cp app-release.apk gs://your-bucket/app/
gsutil cp version.json gs://your-bucket/app/

# Make publicly readable or use signed URLs
```

#### DigitalOcean Spaces
```bash
# Upload using s3cmd or DigitalOcean CLI
s3cmd put app-release.apk s3://your-space/app/
s3cmd put version.json s3://your-space/app/
```

### Option 3: GitHub Releases (Free for Open Source)

```bash
# Create a release on GitHub
# Upload APK as release asset
# Use GitHub API to fetch release info

# version.json would point to GitHub release URL:
{
  "version": 2,
  "apk_url": "https://github.com/yourusername/yourapp/releases/download/v2.0/app-release.apk"
}
```

## 📱 Usage Examples

### Basic Usage (Already Integrated in main.dart)

The update check is already integrated and will run automatically 2 seconds after app startup.

### Manual Check

```dart
import 'package:kitty_cash/services/update_service.dart';

// Check for updates
final updateInfo = await UpdateService().checkForUpdate();

if (updateInfo != null) {
  print('Update available: v${updateInfo.version}');
  print('Message: ${updateInfo.message}');
}
```

### Show Custom Dialog

```dart
import 'package:kitty_cash/widgets/update_dialog.dart';

final shouldUpdate = await showCustomUpdateDialog(
  context: context,
  updateInfo: updateInfo,
  isForceUpdate: false,
);

if (shouldUpdate == true) {
  await UpdateService().openDownloadUrl(updateInfo.apkUrl);
}
```

### Download and Install In-App

```dart
// Download APK
final filePath = await UpdateService().downloadApk(
  apkUrl: updateInfo.apkUrl,
  onProgress: (progress) {
    print('Download progress: ${(progress * 100).toStringAsFixed(1)}%');
  },
);

if (filePath != null) {
  // Install APK
  await UpdateService().installApk(filePath);
}
```

### Get Update Status

```dart
final status = await UpdateService().getUpdateStatus();

print('Has update: ${status.hasUpdate}');
print('Current version: ${status.currentVersion}');
print('Server version: ${status.serverVersion}');
print('Message: ${status.message}');
```

### Force Check (Bypass Rate Limiting)

```dart
// Force check regardless of last check time
final updateInfo = await UpdateService().checkForUpdate(forceCheck: true);
```

### Clear Skipped Version

```dart
// Clear skipped version (useful if user changes mind)
await UpdateService().clearSkippedVersion();
```

## 🎨 Customizing the Update Dialog

### Using the Built-in Dialog

The default dialog is in `lib/widgets/update_dialog.dart`. You can customize it by:

1. Modifying the `UpdateDialog` widget
2. Changing colors, text, layout
3. Adding your branding

### Creating Your Own Dialog

```dart
class MyCustomUpdateDialog extends StatelessWidget {
  final UpdateInfo updateInfo;
  
  const MyCustomUpdateDialog({Key? key, required this.updateInfo}) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    return Dialog(
      // Your custom design here
      child: Column(
        children: [
          // Your custom UI
        ],
      ),
    );
  }
}
```

## 🔧 Configuration Options

### Update Constants (`lib/util/update_constants.dart`)

```dart
class UpdateConstants {
  // Server URL - CHANGE THIS
  static const String versionJsonUrl = 'https://yourwebsite.com/app/version.json';
  
  // Check interval in hours (default: 24)
  static const int checkIntervalHours = 24;
  
  // Storage keys
  static const String lastCheckTimeKey = 'last_update_check_time';
  static const String skippedVersionKey = 'skipped_update_version';
}
```

### Modifying Check Interval

To check more frequently (e.g., every 6 hours):

```dart
static const int checkIntervalHours = 6;
```

To check every time (not recommended):

```dart
static const int checkIntervalHours = 0;
```

## 🐛 Troubleshooting

### Update Not Showing

1. **Check version numbers**: Ensure server version > app build number
2. **Check URL**: Verify version.json URL is correct and accessible
3. **Check internet**: Ensure device has internet connection
4. **Check logs**: Look for error messages in console
5. **Clear cache**: Uninstall and reinstall app to clear cached data

### APK Download Fails

1. **Check permissions**: Ensure storage permissions are granted
2. **Check URL**: Verify APK URL is correct and accessible
3. **Check storage**: Ensure device has enough storage space
4. **Check network**: Ensure stable internet connection

### Installation Fails

1. **Enable unknown sources**: User must allow installation from unknown sources
2. **Check signature**: APK must be signed with the same key
3. **Check Android version**: Some features require Android 7.0+
4. **Check permissions**: Ensure REQUEST_INSTALL_PACKAGES permission is granted

### Permission Issues

For Android 13+ (API 33+), you may need to request additional permissions:

```dart
// In your code, request permissions before download
var status = await Permission.storage.status;
if (!status.isGranted) {
  status = await Permission.storage.request();
}
```

## 📊 Monitoring and Analytics

### Track Update Success

```dart
// Add analytics to track update attempts
Future<void> trackUpdateAttempt({
  required int fromVersion,
  required int toVersion,
  required bool success,
}) async {
  // Send to your analytics service
  // Example: Firebase Analytics
  await FirebaseAnalytics.instance.logEvent(
    name: 'app_update_attempt',
    parameters: {
      'from_version': fromVersion,
      'to_version': toVersion,
      'success': success,
    },
  );
}
```

### Monitor Server

Set up monitoring for:
- version.json availability
- APK download success rate
- Server response times
- Bandwidth usage

## 🔄 Update Workflow

### For Each New Release

1. **Build new APK**
   ```bash
   flutter build apk --release
   ```

2. **Update version in pubspec.yaml**
   ```yaml
   version: 1.0.1+2
   ```

3. **Upload APK to server**
   ```bash
   scp app-release.apk user@server:/var/www/your-website/app/app-release-v2.apk
   ```

4. **Update version.json**
   ```json
   {
     "version": 2,
     "apk_url": "https://yourwebsite.com/app/app-release-v2.apk",
     "message": "New features and bug fixes",
     "force_update": false
   }
   ```

5. **Test the update**
   - Install old version on test device
   - Open app and verify update dialog appears
   - Test download and installation

## 📝 Best Practices

1. **Always test updates** before releasing to production
2. **Use force_update sparingly** - only for critical security updates
3. **Provide clear update messages** explaining what's new
4. **Keep old APKs available** for users who can't update immediately
5. **Monitor update adoption** to ensure users are updating
6. **Use CDN** for faster downloads globally
7. **Implement rollback plan** in case of issues
8. **Sign APKs consistently** with the same keystore
9. **Document changes** in release notes
10. **Test on different Android versions** to ensure compatibility

## 🆘 Support

If you encounter issues:

1. Check the debug logs in console
2. Verify server configuration
3. Test with a simple HTTP client to ensure server is working
4. Check Android permissions
5. Review this guide for common issues

## 📄 License

This implementation is provided as-is for your use in your Flutter applications.

---

**Note**: This implementation is for Android only. iOS apps must use the App Store for updates due to Apple's policies.