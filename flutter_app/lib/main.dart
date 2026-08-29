
import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';

import 'src/app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('Flutter framework error: ${details.exceptionAsString()}');
    debugPrintStack(stackTrace: details.stack);
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Uncaught Flutter platform error: $error');
    debugPrintStack(stackTrace: stack);
    return true;
  };

  runZonedGuarded(
    () => runApp(const DentalFlutterApp()),
    (error, stack) {
      debugPrint('Uncaught Dart zone error: $error');
      debugPrintStack(stackTrace: stack);
    },
  );
}
