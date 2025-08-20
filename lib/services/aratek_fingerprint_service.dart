// lib/services/aratek_fingerprint_service.dart
import 'dart:async';

import 'package:flutter/services.dart';

class AratekFingerprintService {
  static const MethodChannel _channel = MethodChannel('aratek_fingerprint');

  /// Initialize the Aratek SDK
  /// Returns a map with initialization details
  static Future<Map<String, dynamic>> initializeSDK() async {
    try {
      final result = await _channel.invokeMethod('initializeSDK');
      return Map<String, dynamic>.from(result);
    } on PlatformException catch (e) {
      throw AratekException(
        code: e.code,
        message: e.message ?? 'Unknown error',
        details: e.details,
      );
    }
  }

  /// Enroll a fingerprint
  /// [id] - Optional ID, if null, a free ID will be assigned
  /// Returns a map with enrollment result
  static Future<Map<String, dynamic>> enrollFingerprint({int? id}) async {
    try {
      final result = await _channel.invokeMethod('enrollFingerprint', {
        'id': id,
      });
      return Map<String, dynamic>.from(result);
    } on PlatformException catch (e) {
      throw AratekException(
        code: e.code,
        message: e.message ?? 'Unknown error',
        details: e.details,
      );
    }
  }

  /// Verify a fingerprint against a specific ID (1:1 matching)
  /// [id] - The ID to verify against
  /// Returns a map with verification result
  static Future<Map<String, dynamic>> verifyFingerprint(int id) async {
    try {
      final result = await _channel.invokeMethod('verifyFingerprint', {
        'id': id,
      });
      return Map<String, dynamic>.from(result);
    } on PlatformException catch (e) {
      throw AratekException(
        code: e.code,
        message: e.message ?? 'Unknown error',
        details: e.details,
      );
    }
  }

  /// Identify a fingerprint (1:N matching)
  /// Searches the entire database for a match
  /// Returns a map with identification result
  static Future<Map<String, dynamic>> identifyFingerprint() async {
    try {
      final result = await _channel.invokeMethod('identifyFingerprint');
      return Map<String, dynamic>.from(result);
    } on PlatformException catch (e) {
      throw AratekException(
        code: e.code,
        message: e.message ?? 'Unknown error',
        details: e.details,
      );
    }
  }

  /// Get the number of enrolled fingerprints
  static Future<int> getEnrolledCount() async {
    try {
      final count = await _channel.invokeMethod('getEnrolledCount');
      return count as int;
    } on PlatformException catch (e) {
      throw AratekException(
        code: e.code,
        message: e.message ?? 'Unknown error',
        details: e.details,
      );
    }
  }

  /// Delete a specific fingerprint by ID
  /// [id] - The ID of the fingerprint to delete
  static Future<Map<String, dynamic>> deleteFingerprint(int id) async {
    try {
      final result = await _channel.invokeMethod('deleteFingerprint', {
        'id': id,
      });
      return Map<String, dynamic>.from(result);
    } on PlatformException catch (e) {
      throw AratekException(
        code: e.code,
        message: e.message ?? 'Unknown error',
        details: e.details,
      );
    }
  }

  /// Clear all fingerprints from the database
  static Future<Map<String, dynamic>> clearDatabase() async {
    try {
      final result = await _channel.invokeMethod('clearDatabase');
      return Map<String, dynamic>.from(result);
    } on PlatformException catch (e) {
      throw AratekException(
        code: e.code,
        message: e.message ?? 'Unknown error',
        details: e.details,
      );
    }
  }

  /// Get a free ID for enrollment
  static Future<int> getFreeId() async {
    try {
      final id = await _channel.invokeMethod('getFreeId');
      return id as int;
    } on PlatformException catch (e) {
      throw AratekException(
        code: e.code,
        message: e.message ?? 'Unknown error',
        details: e.details,
      );
    }
  }

  /// Get SDK version
  static Future<String> getSdkVersion() async {
    try {
      final version = await _channel.invokeMethod('getSdkVersion');
      return version as String;
    } on PlatformException catch (e) {
      throw AratekException(
        code: e.code,
        message: e.message ?? 'Unknown error',
        details: e.details,
      );
    }
  }

  /// Cleanup resources
  static Future<void> cleanup() async {
    try {
      await _channel.invokeMethod('cleanup');
    } on PlatformException catch (e) {
      throw AratekException(
        code: e.code,
        message: e.message ?? 'Unknown error',
        details: e.details,
      );
    }
  }
}

/// Custom exception class for Aratek SDK errors
class AratekException implements Exception {
  final String code;
  final String message;
  final dynamic details;

  const AratekException({
    required this.code,
    required this.message,
    this.details,
  });

  @override
  String toString() {
    return 'AratekException($code): $message';
  }

  /// Check if the error is related to initialization
  bool get isInitializationError =>
      code == 'NOT_INITIALIZED' ||
      code == 'BIONE_INIT_ERROR' ||
      code == 'INIT_ERROR';

  /// Check if the error is related to capture
  bool get isCaptureError =>
      code == 'CAPTURE_FAILED' || code == 'INSUFFICIENT_CAPTURES';

  /// Check if the error is related to enrollment
  bool get isEnrollmentError =>
      code == 'ID_OCCUPIED' ||
      code == 'ENROLL_FAILED' ||
      code == 'TEMPLATE_CREATION_FAILED';

  /// Get user-friendly error message
  String get userFriendlyMessage {
    switch (code) {
      case 'NOT_INITIALIZED':
        return 'Fingerprint scanner not initialized';
      case 'CAPTURE_FAILED':
        return 'Failed to capture fingerprint. Please try again.';
      case 'INSUFFICIENT_CAPTURES':
        return 'Could not capture enough fingerprint samples. Please ensure finger is clean and properly placed.';
      case 'ID_OCCUPIED':
        return 'This ID is already enrolled';
      case 'NO_FREE_ID':
        return 'Database is full, no free ID available';
      case 'ENROLL_FAILED':
        return 'Enrollment failed. Please try again.';
      case 'TEMPLATE_CREATION_FAILED':
        return 'Failed to create fingerprint template';
      default:
        return message;
    }
  }
}
