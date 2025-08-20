// lib/main.dart
import 'package:flutter/material.dart';

import 'pages/fingerprint_demo_page.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aratek SDK Demo',
      theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true),
      home: const FingerprintDemoPage(),
      debugShowCheckedModeBanner: false,
    );
  }
}
