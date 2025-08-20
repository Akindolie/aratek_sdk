// lib/pages/fingerprint_demo_page.dart
import 'package:flutter/material.dart';

import '../services/aratek_fingerprint_service.dart';
import '../utils/permission_handler.dart';

class FingerprintDemoPage extends StatefulWidget {
  const FingerprintDemoPage({Key? key}) : super(key: key);

  @override
  State<FingerprintDemoPage> createState() => _FingerprintDemoPageState();
}

class _FingerprintDemoPageState extends State<FingerprintDemoPage> {
  String _status = 'Not initialized';
  bool _isInitialized = false;
  bool _isLoading = false;
  int _enrolledCount = 0;
  String _sdkVersion = 'Unknown';

  @override
  void initState() {
    super.initState();
    _checkPermissionsAndInitialize();
  }

  Future<void> _checkPermissionsAndInitialize() async {
    setState(() => _isLoading = true);

    try {
      // Check and request permissions
      bool hasPermissions = await PermissionHelper.handlePermissions(context);
      if (!hasPermissions) {
        setState(() {
          _status = 'Permissions denied';
          _isLoading = false;
        });
        return;
      }

      await _initializeSDK();
    } catch (e) {
      setState(() {
        _status = 'Permission check failed: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _initializeSDK() async {
    try {
      setState(() => _status = 'Initializing SDK...');

      final result = await AratekFingerprintService.initializeSDK();

      setState(() {
        _status = 'SDK initialized successfully';
        _isInitialized = true;
        _isLoading = false;
      });

      // Get initial data
      await _refreshData();
    } on AratekException catch (e) {
      setState(() {
        _status = 'Initialization failed: ${e.userFriendlyMessage}';
        _isInitialized = false;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _status = 'Unexpected error: $e';
        _isInitialized = false;
        _isLoading = false;
      });
    }
  }

  Future<void> _refreshData() async {
    if (!_isInitialized) return;

    try {
      final count = await AratekFingerprintService.getEnrolledCount();
      final version = await AratekFingerprintService.getSdkVersion();

      setState(() {
        _enrolledCount = count;
        _sdkVersion = version;
      });
    } catch (e) {
      // Handle error silently for refresh
    }
  }

  Future<void> _enrollFingerprint() async {
    if (!_isInitialized || _isLoading) return;

    setState(() => _isLoading = true);

    try {
      setState(() => _status = 'Place finger on scanner for enrollment...');

      final result = await AratekFingerprintService.enrollFingerprint();

      setState(() {
        _status =
            'Enrollment successful! ID: ${result['id']}, Captures: ${result['captureCount']}';
        _isLoading = false;
      });

      await _refreshData();
    } on AratekException catch (e) {
      setState(() {
        _status = 'Enrollment failed: ${e.userFriendlyMessage}';
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _status = 'Unexpected error during enrollment: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _identifyFingerprint() async {
    if (!_isInitialized || _isLoading) return;

    setState(() => _isLoading = true);

    try {
      setState(() => _status = 'Place finger on scanner for identification...');

      final result = await AratekFingerprintService.identifyFingerprint();

      if (result['matched'] == true) {
        setState(() => _status = 'Identified! ID: ${result['id']}');
      } else {
        setState(() => _status = 'No match found');
      }

      setState(() => _isLoading = false);
    } on AratekException catch (e) {
      setState(() {
        _status = 'Identification failed: ${e.userFriendlyMessage}';
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _status = 'Unexpected error during identification: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _verifyFingerprint() async {
    if (!_isInitialized || _isLoading || _enrolledCount == 0) return;

    // Show dialog to enter ID
    final id = await _showIdInputDialog('Verify Fingerprint');
    if (id == null) return;

    setState(() => _isLoading = true);

    try {
      setState(() => _status = 'Place finger on scanner for verification...');

      final result = await AratekFingerprintService.verifyFingerprint(id);

      if (result['matched'] == true) {
        setState(() => _status = 'Verification successful! ID: $id');
      } else {
        setState(() => _status = 'Verification failed - no match for ID: $id');
      }

      setState(() => _isLoading = false);
    } on AratekException catch (e) {
      setState(() {
        _status = 'Verification failed: ${e.userFriendlyMessage}';
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _status = 'Unexpected error during verification: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteFingerprint() async {
    if (!_isInitialized || _isLoading || _enrolledCount == 0) return;

    // Show dialog to enter ID
    final id = await _showIdInputDialog('Delete Fingerprint');
    if (id == null) return;

    setState(() => _isLoading = true);

    try {
      setState(() => _status = 'Deleting fingerprint...');

      final result = await AratekFingerprintService.deleteFingerprint(id);

      if (result['success'] == true) {
        setState(() => _status = 'Deleted fingerprint with ID: $id');
        await _refreshData();
      } else {
        setState(() => _status = 'Failed to delete fingerprint with ID: $id');
      }

      setState(() => _isLoading = false);
    } on AratekException catch (e) {
      setState(() {
        _status = 'Delete failed: ${e.userFriendlyMessage}';
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _status = 'Unexpected error during delete: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _clearDatabase() async {
    if (!_isInitialized || _isLoading || _enrolledCount == 0) return;

    // Show confirmation dialog
    final confirmed = await _showConfirmationDialog(
      'Clear Database',
      'Are you sure you want to delete all enrolled fingerprints? This action cannot be undone.',
    );
    if (!confirmed) return;

    setState(() => _isLoading = true);

    try {
      setState(() => _status = 'Clearing database...');

      final result = await AratekFingerprintService.clearDatabase();

      if (result['success'] == true) {
        setState(() => _status = 'Database cleared successfully');
        await _refreshData();
      } else {
        setState(() => _status = 'Failed to clear database');
      }

      setState(() => _isLoading = false);
    } on AratekException catch (e) {
      setState(() {
        _status = 'Clear failed: ${e.userFriendlyMessage}';
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _status = 'Unexpected error during clear: $e';
        _isLoading = false;
      });
    }
  }

  Future<int?> _showIdInputDialog(String title) async {
    final controller = TextEditingController();

    return showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Enter ID',
            hintText: 'Fingerprint ID',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final id = int.tryParse(controller.text);
              Navigator.pop(context, id);
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Future<bool> _showConfirmationDialog(String title, String message) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: const Text('Confirm'),
              ),
            ],
          ),
        ) ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Aratek Fingerprint Demo'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _refreshData),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Status Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Status',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _status,
                      style: TextStyle(
                        fontSize: 14,
                        color: _isInitialized ? Colors.green : Colors.orange,
                      ),
                    ),
                    if (_isLoading)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: LinearProgressIndicator(),
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Info Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Information',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text('SDK Version: $_sdkVersion'),
                    Text('Enrolled Count: $_enrolledCount'),
                    Text('Status: ${_isInitialized ? "Ready" : "Not Ready"}'),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Action Buttons
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 2,
                children: [
                  ElevatedButton.icon(
                    onPressed: _isInitialized && !_isLoading
                        ? _enrollFingerprint
                        : null,
                    icon: const Icon(Icons.fingerprint),
                    label: const Text('Enroll'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                    ),
                  ),

                  ElevatedButton.icon(
                    onPressed: _isInitialized && !_isLoading
                        ? _identifyFingerprint
                        : null,
                    icon: const Icon(Icons.search),
                    label: const Text('Identify'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                    ),
                  ),

                  ElevatedButton.icon(
                    onPressed:
                        _isInitialized && !_isLoading && _enrolledCount > 0
                        ? _verifyFingerprint
                        : null,
                    icon: const Icon(Icons.verified),
                    label: const Text('Verify'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                    ),
                  ),

                  ElevatedButton.icon(
                    onPressed:
                        _isInitialized && !_isLoading && _enrolledCount > 0
                        ? _deleteFingerprint
                        : null,
                    icon: const Icon(Icons.delete),
                    label: const Text('Delete'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                    ),
                  ),

                  ElevatedButton.icon(
                    onPressed:
                        _isInitialized && !_isLoading && _enrolledCount > 0
                        ? _clearDatabase
                        : null,
                    icon: const Icon(Icons.clear_all),
                    label: const Text('Clear All'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red[800],
                    ),
                  ),

                  ElevatedButton.icon(
                    onPressed: !_isInitialized && !_isLoading
                        ? _initializeSDK
                        : null,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Initialize'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    // Cleanup when page is disposed
    if (_isInitialized) {
      AratekFingerprintService.cleanup().catchError((e) {
        // Handle cleanup error silently
      });
    }
    super.dispose();
  }
}
