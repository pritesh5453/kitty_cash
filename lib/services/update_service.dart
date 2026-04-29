import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../util/update_constants.dart';

/// Model class for update information from server
class UpdateInfo {
  final int version;
  final String apkUrl;
  final String message;
  final bool? forceUpdate;

  UpdateInfo({
    required this.version,
    required this.apkUrl,
    required this.message,
    this.forceUpdate = false,
  });

  factory UpdateInfo.fromJson(Map<String, dynamic> json) {
    return UpdateInfo(
      version: json['version'] as int,
      apkUrl: json['apk_url'] as String,
      message: json['message'] as String,
      forceUpdate: json['force_update'] as bool?,
    );
  }
}

/// Service to check for app updates and handle APK downloads
class UpdateService {
  static final UpdateService _instance = UpdateService._internal();
  factory UpdateService() => _instance;
  UpdateService._internal();

  // Timeout duration for network requests
  static const Duration _timeout = Duration(seconds: 30);

  /// Check if update is available
  /// Returns UpdateInfo if update available, null otherwise
  Future<UpdateInfo?> checkForUpdate({bool forceCheck = false}) async {
    try {
      // Check if we should skip based on last check time (unless force check)
      if (!forceCheck) {
        final shouldSkip = await _shouldSkipCheck();
        if (shouldSkip) {
          debugPrint('⏭️ Skipping update check (too soon since last check)');
          return null;
        }
      }

      // Get current app version
      final packageInfo = await PackageInfo.fromPlatform();
      final int currentVersion = int.tryParse(packageInfo.buildNumber) ?? 0;

      debugPrint('🔍 Checking for update... Current version: $currentVersion');

      // Fetch version info from server
      final response = await http
          .get(Uri.parse(UpdateConstants.versionJsonUrl))
          .timeout(_timeout);

      // Update last check time
      await _updateLastCheckTime();

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonData = json.decode(response.body);
        final UpdateInfo updateInfo = UpdateInfo.fromJson(jsonData);

        debugPrint('📱 Server version: ${updateInfo.version}');

        // Compare versions
        if (updateInfo.version > currentVersion) {
          // Check if user previously skipped this version
          if (!forceCheck) {
            final skippedVersion = await _getSkippedVersion();
            if (skippedVersion == updateInfo.version) {
              debugPrint('⏭️ User skipped this version: ${updateInfo.version}');
              return null;
            }
          }

          debugPrint('✅ Update available: v${updateInfo.version}');
          return updateInfo;
        } else {
          debugPrint('✅ App is up to date');
          return null;
        }
      } else {
        debugPrint('❌ Failed to fetch version info: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      debugPrint('❌ Error checking for update: $e');
      return null;
    }
  }

  /// Check if we should skip update check based on last check time
  Future<bool> _shouldSkipCheck() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastCheckTime = prefs.getInt(UpdateConstants.lastCheckTimeKey);

      if (lastCheckTime == null) return false;

      final now = DateTime.now().millisecondsSinceEpoch;
      final hoursSinceLastCheck = (now - lastCheckTime) / (1000 * 60 * 60);

      return hoursSinceLastCheck < UpdateConstants.checkIntervalHours;
    } catch (e) {
      debugPrint('❌ Error checking last check time: $e');
      return false;
    }
  }

  /// Update last check time
  Future<void> _updateLastCheckTime() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        UpdateConstants.lastCheckTimeKey,
        DateTime.now().millisecondsSinceEpoch,
      );
    } catch (e) {
      debugPrint('❌ Error updating last check time: $e');
    }
  }

  /// Get skipped version
  Future<int?> _getSkippedVersion() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(UpdateConstants.skippedVersionKey);
    } catch (e) {
      debugPrint('❌ Error getting skipped version: $e');
      return null;
    }
  }

  /// Save skipped version
  Future<void> _saveSkippedVersion(int version) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(UpdateConstants.skippedVersionKey, version);
    } catch (e) {
      debugPrint('❌ Error saving skipped version: $e');
    }
  }

  /// Clear skipped version (call this when user decides to update)
  Future<void> clearSkippedVersion() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(UpdateConstants.skippedVersionKey);
    } catch (e) {
      debugPrint('❌ Error clearing skipped version: $e');
    }
  }

  /// Show update dialog
  /// Returns true if user clicked "Update Now", false otherwise
  Future<bool> showUpdateDialog({
    required BuildContext context,
    required UpdateInfo updateInfo,
    bool isForceUpdate = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: !isForceUpdate, // Can't dismiss if force update
      builder: (BuildContext dialogContext) {
        return WillPopScope(
          onWillPop: () async => !isForceUpdate,
          child: AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Row(
              children: [
                Icon(
                  Icons.system_update,
                  color: Theme.of(context).primaryColor,
                  size: 32,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Update Available',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(updateInfo.message, style: const TextStyle(fontSize: 16)),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline, color: Colors.blue),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'A new version is available. Please update to get the latest features and improvements.',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.blue[900],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              if (!isForceUpdate)
                TextButton(
                  onPressed: () async {
                    // Save skipped version
                    await _saveSkippedVersion(updateInfo.version);
                    Navigator.of(dialogContext).pop(false);
                  },
                  child: const Text(
                    'Later',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              ElevatedButton.icon(
                onPressed: () async {
                  // Clear skipped version when user decides to update
                  await clearSkippedVersion();
                  Navigator.of(dialogContext).pop(true);
                },
                icon: const Icon(Icons.download),
                label: const Text('Update Now'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
    return result ?? false;
  }

  /// Open APK download URL in browser
  Future<bool> openDownloadUrl(String apkUrl) async {
    try {
      final Uri uri = Uri.parse(apkUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(
          uri,
          mode: LaunchMode.externalApplication, // Open in external browser
        );
        debugPrint('✅ Download URL opened: $apkUrl');
        return true;
      } else {
        debugPrint('❌ Cannot launch URL: $apkUrl');
        return false;
      }
    } catch (e) {
      debugPrint('❌ Error opening download URL: $e');
      return false;
    }
  }

  /// Download APK file inside the app (Android only)
  /// Returns the path to downloaded file or null if failed
  Future<String?> downloadApk({
    required String apkUrl,
    Function(double progress)? onProgress,
  }) async {
    if (!Platform.isAndroid) {
      debugPrint('❌ APK download only supported on Android');
      return null;
    }

    try {
      // Request storage permission
      if (Platform.version.startsWith('3.')) {
        // For Android 13+ (API 33+)
        var status = await Permission.storage.status;
        if (!status.isGranted) {
          status = await Permission.storage.request();
          if (!status.isGranted) {
            debugPrint('❌ Storage permission denied');
            return null;
          }
        }
      }

      // Get downloads directory
      Directory? directory;
      if (Platform.isAndroid) {
        directory = await getExternalStorageDirectory();
      }

      if (directory == null) {
        debugPrint('❌ Could not get storage directory');
        return null;
      }

      // Create Downloads folder if it doesn't exist
      final String savePath = '${directory.path}/Downloads';
      await Directory(savePath).create(recursive: true);

      // Extract filename from URL or use default
      String fileName = 'app-update.apk';
      try {
        final uri = Uri.parse(apkUrl);
        final pathSegments = uri.pathSegments;
        if (pathSegments.isNotEmpty) {
          fileName = pathSegments.last;
          if (!fileName.endsWith('.apk')) {
            fileName = 'app-update.apk';
          }
        }
      } catch (e) {
        debugPrint('⚠️ Could not extract filename from URL, using default');
      }

      final String filePath = '$savePath/$fileName';

      debugPrint('📥 Downloading APK to: $filePath');

      // Download using Dio for progress tracking
      final dio = Dio();
      await dio
          .download(
            apkUrl,
            filePath,
            onReceiveProgress: (received, total) {
              if (total != -1) {
                final progress = received / total;
                debugPrint(
                  '📊 Download progress: ${(progress * 100).toStringAsFixed(1)}%',
                );
                onProgress?.call(progress);
              }
            },
          )
          .timeout(_timeout);

      debugPrint('✅ APK downloaded successfully: $filePath');
      return filePath;
    } catch (e) {
      debugPrint('❌ Error downloading APK: $e');
      return null;
    }
  }

  /// Install APK file (Android only)
  /// Note: This requires additional setup in AndroidManifest.xml
  Future<bool> installApk(String filePath) async {
    if (!Platform.isAndroid) {
      debugPrint('❌ APK installation only supported on Android');
      return false;
    }

    try {
      final file = File(filePath);
      if (!await file.exists()) {
        debugPrint('❌ APK file not found: $filePath');
        return false;
      }

      // For Android 7.0+ (API 24+), we need to use FileProvider
      // This is handled by url_launcher with the right intent
      final Uri uri = Platform.isAndroid
          ? Uri.parse(
              'package:com.example.app',
            ) // This will be handled by system
          : Uri.file(filePath);

      // Try to open the APK file
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
        debugPrint('✅ Installation intent launched');
        return true;
      } else {
        debugPrint('❌ Cannot launch installation');
        return false;
      }
    } catch (e) {
      debugPrint('❌ Error installing APK: $e');
      return false;
    }
  }

  /// Complete update flow: Check -> Show Dialog -> Download -> Install
  Future<void> performUpdateFlow({
    required BuildContext context,
    bool autoDownload = false,
    Function(double progress)? onDownloadProgress,
  }) async {
    try {
      // Step 1: Check for update
      final updateInfo = await checkForUpdate();
      if (updateInfo == null) {
        debugPrint('✅ No update available');
        return;
      }

      // Step 2: Show update dialog
      final shouldUpdate = await showUpdateDialog(
        context: context,
        updateInfo: updateInfo,
        isForceUpdate: updateInfo.forceUpdate ?? false,
      );

      if (!shouldUpdate) {
        debugPrint('ℹ️ User declined update');
        return;
      }

      // Step 3: Download and install (if auto-download enabled)
      if (autoDownload && Platform.isAndroid) {
        debugPrint('📥 Auto-downloading APK...');

        // You could show a progress dialog here
        final filePath = await downloadApk(
          apkUrl: updateInfo.apkUrl,
          onProgress: onDownloadProgress,
        );

        if (filePath != null) {
          debugPrint('📲 Installing APK...');
          await installApk(filePath);
        } else {
          // Fallback to browser download
          debugPrint('⚠️ Download failed, opening browser...');
          await openDownloadUrl(updateInfo.apkUrl);
        }
      } else {
        // Step 3: Open browser for manual download
        debugPrint('🌐 Opening browser for download...');
        await openDownloadUrl(updateInfo.apkUrl);
      }
    } catch (e) {
      debugPrint('❌ Error in update flow: $e');
      // Fallback to browser download
      try {
        final updateInfo = await checkForUpdate();
        if (updateInfo != null) {
          await openDownloadUrl(updateInfo.apkUrl);
        }
      } catch (e2) {
        debugPrint('❌ Fallback also failed: $e2');
      }
    }
  }

  /// Simple method to check and prompt update (call from splash screen)
  Future<void> checkAndUpdate(BuildContext context) async {
    final updateInfo = await checkForUpdate();
    if (updateInfo != null) {
      final shouldUpdate = await showUpdateDialog(
        context: context,
        updateInfo: updateInfo,
        isForceUpdate: updateInfo.forceUpdate ?? false,
      );

      if (shouldUpdate) {
        await openDownloadUrl(updateInfo.apkUrl);
      }
    }
  }

  /// Check for updates and return detailed status
  Future<UpdateStatus> getUpdateStatus() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      final int currentVersion = int.tryParse(packageInfo.buildNumber) ?? 0;

      final response = await http
          .get(Uri.parse(UpdateConstants.versionJsonUrl))
          .timeout(_timeout);

      await _updateLastCheckTime();

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonData = json.decode(response.body);
        final UpdateInfo updateInfo = UpdateInfo.fromJson(jsonData);

        if (updateInfo.version > currentVersion) {
          return UpdateStatus(
            hasUpdate: true,
            currentVersion: currentVersion,
            serverVersion: updateInfo.version,
            updateInfo: updateInfo,
            message: 'Update available: v${updateInfo.version}',
          );
        } else {
          return UpdateStatus(
            hasUpdate: false,
            currentVersion: currentVersion,
            serverVersion: updateInfo.version,
            message: 'App is up to date',
          );
        }
      } else {
        return UpdateStatus(
          hasUpdate: false,
          currentVersion: currentVersion,
          message: 'Failed to check for updates',
          error: 'Server returned ${response.statusCode}',
        );
      }
    } catch (e) {
      return UpdateStatus(
        hasUpdate: false,
        message: 'Error checking for updates',
        error: e.toString(),
      );
    }
  }
}

/// Status of update check
class UpdateStatus {
  final bool hasUpdate;
  final int? currentVersion;
  final int? serverVersion;
  final UpdateInfo? updateInfo;
  final String message;
  final String? error;

  UpdateStatus({
    required this.hasUpdate,
    this.currentVersion,
    this.serverVersion,
    this.updateInfo,
    required this.message,
    this.error,
  });
}
