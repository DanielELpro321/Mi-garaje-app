import 'package:flutter/services.dart';

import 'error_log.dart';

/// Reconocimiento de texto en fotos, implementado en código nativo:
/// ML Kit en Android (`MainActivity.kt`) y Vision en iOS (`AppDelegate.swift`).
/// No usa plugins de Flutter para no tocar CocoaPods.
abstract final class TextRecognition {
  static const _channel = MethodChannel('mi_garaje/text_recognition');

  /// Texto encontrado en la imagen, o `null` si no se pudo leer.
  static Future<String?> recognize(String imagePath) async {
    try {
      return await _channel.invokeMethod<String>('recognizeText', {
        'path': imagePath,
      });
    } on MissingPluginException {
      return null;
    } catch (error, stack) {
      await ErrorLog.record(error, stack, context: 'leer-documento');
      return null;
    }
  }
}
