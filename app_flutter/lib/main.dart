import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'services/error_log.dart';
import 'theme/app_theme.dart';

export 'app.dart' show GarageApp;

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Guarda los errores no controlados en el registro (Perfil → Registro de
  // errores) para poder diagnosticar fallos en el teléfono.
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    ErrorLog.record(details.exception, details.stack, context: 'flutter');
  };
  WidgetsBinding.instance.platformDispatcher.onError = (error, stack) {
    ErrorLog.record(error, stack, context: 'plataforma');
    return true;
  };

  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(appSystemOverlay);
  runApp(const GarageApp());
}
