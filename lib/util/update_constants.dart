/// Constants for in-app update system
class UpdateConstants {
  // Server URL for version.json - CHANGE THIS TO YOUR ACTUAL URL
  static const String versionJsonUrl =
      'https://yourwebsite.com/app/version.json';

  // Minimum interval between update checks (in hours)
  static const int checkIntervalHours = 24;

  // Storage key for last check time
  static const String lastCheckTimeKey = 'last_update_check_time';

  // Storage key for skipped version
  static const String skippedVersionKey = 'skipped_update_version';
}

/// Example version.json structure for your server
///
/// Save this as version.json on your server at the URL specified above
///
/// Example content:
/// {
///   "version": 2,
///   "apk_url": "https://yourwebsite.com/app/app-release.apk",
///   "message": "Bug fixes and performance improvements. Enhanced security features.",
///   "force_update": false,
///   "release_notes": "https://yourwebsite.com/app/release-notes-v2.md",
///   "min_sdk_version": 21,
///   "file_size_mb": 45.2,
///   "checksum": "sha256_hash_of_apk_file"
/// }
class VersionJsonExample {
  static const String example = '''
{
  "version": 2,
  "apk_url": "https://yourwebsite.com/app/app-release.apk",
  "message": "What's New in Version 2.0:\\n\\n• Bug fixes and performance improvements\\n• Enhanced security features\\n• Improved user interface\\n• New payment methods added",
  "force_update": false,
  "release_notes": "https://yourwebsite.com/app/release-notes-v2.md",
  "min_sdk_version": 21,
  "file_size_mb": 45.2,
  "checksum": "sha256_hash_of_apk_file_for_verification"
}
''';

  static const String forceUpdateExample = '''
{
  "version": 3,
  "apk_url": "https://yourwebsite.com/app/app-release-v3.apk",
  "message": "Critical security update. Please update immediately to continue using the app.",
  "force_update": true,
  "release_notes": "https://yourwebsite.com/app/release-notes-v3.md",
  "min_sdk_version": 23,
  "file_size_mb": 48.5,
  "checksum": "sha256_hash_of_apk_file"
}
''';
}

/// Server setup instructions
class ServerSetupGuide {
  static const String instructions = '''
SERVER SETUP INSTRUCTIONS:
==========================

1. Create a directory on your server:
   /app/ (or any path you prefer)

2. Upload your APK file:
   app-release.apk (or app-release-v2.apk for version 2, etc.)

3. Create version.json file with the following structure:
   - version: Integer (increment this for each new release)
   - apk_url: Full URL to your APK file
   - message: Update message to display to users
   - force_update: Boolean (true = user must update, false = can skip)
   
4. Optional fields:
   - release_notes: URL to detailed release notes
   - min_sdk_version: Minimum Android SDK version required
   - file_size_mb: APK file size in MB
   - checksum: SHA256 hash for APK verification

5. Ensure your server:
   - Supports HTTPS (recommended for security)
   - Has proper CORS headers if needed
   - Has sufficient bandwidth for APK downloads
   - Uses CDN for faster downloads (recommended)

6. Update the version.json whenever you release a new version:
   - Increment the version number
   - Update the apk_url to point to the new APK
   - Update the message with new features/fixes
   - Set force_update to true for critical updates

Example directory structure:
/your-website/
  /app/
    version.json
    app-release.apk
    app-release-v2.apk
    app-release-v3.apk
    release-notes-v2.md
    release-notes-v3.md
''';
}
