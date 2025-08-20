// lib/utils/permission_handler.dart
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionHelper {
  /// Request all necessary permissions for Aratek SDK
  static Future<bool> requestPermissions() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.storage,
      Permission.phone,
    ].request();

    bool allGranted = true;
    statuses.forEach((permission, status) {
      if (status != PermissionStatus.granted) {
        allGranted = false;
      }
    });

    return allGranted;
  }

  /// Check if all permissions are granted
  static Future<bool> arePermissionsGranted() async {
    bool storageGranted = await Permission.storage.isGranted;
    bool phoneGranted = await Permission.phone.isGranted;

    return storageGranted && phoneGranted;
  }

  /// Show permission dialog
  static Future<bool> showPermissionDialog(BuildContext context) async {
    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext context) {
            return AlertDialog(
              title: const Text('Permissions Required'),
              content: const Text(
                'This app needs storage and phone permissions to work with the fingerprint scanner. Please grant the required permissions.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('Grant Permissions'),
                ),
              ],
            );
          },
        ) ??
        false;
  }

  /// Handle permission request with user dialog
  static Future<bool> handlePermissions(BuildContext context) async {
    // First check if permissions are already granted
    if (await arePermissionsGranted()) {
      return true;
    }

    // Show dialog to user
    bool userConsent = await showPermissionDialog(context);
    if (!userConsent) {
      return false;
    }

    // Request permissions
    bool granted = await requestPermissions();

    if (!granted) {
      // Show dialog to go to settings
      await showSettingsDialog(context);
      return false;
    }

    return true;
  }

  /// Show dialog to redirect to app settings
  static Future<void> showSettingsDialog(BuildContext context) async {
    await showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Permissions Denied'),
          content: const Text(
            'Some permissions were denied. Please go to app settings and grant the required permissions manually.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                openAppSettings();
              },
              child: const Text('Open Settings'),
            ),
          ],
        );
      },
    );
  }
}
