import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Release builds paint an exception as a blank gray box; show a readable message instead.
  ErrorWidget.builder = (details) => Material(
        color: const Color(0xFFF4F7F1),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Text(
              'This section could not be shown. Please go back and try again.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey.shade700,
                fontSize: 14,
                decoration: TextDecoration.none,
              ),
            ),
          ),
        ),
      );
  runApp(const ProviderScope(child: SahayakApp()));
}
