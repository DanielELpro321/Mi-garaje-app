import 'dart:io';

import 'package:flutter/foundation.dart';

import '../data/image_storage.dart';

/// Registro local de errores (`error_log.txt` en la carpeta de la app).
///
/// Sirve para diagnosticar fallos en el iPhone sin Mac: se ve desde
/// Perfil → Registro de errores. No captura cierres nativos (memoria), que
/// solo aparecen en Ajustes → Privacidad → Análisis → Datos de análisis.
abstract final class ErrorLog {
  static const _fileName = 'error_log.txt';
  static const _maxBytes = 64 * 1024;

  static File? get _file {
    final dir = ImageStorage.directory;
    return dir == null ? null : File('$dir/$_fileName');
  }

  static Future<void> record(
    Object error,
    StackTrace? stack, {
    String context = 'app',
  }) async {
    debugPrint('[$context] $error');
    final file = _file;
    if (file == null) return;
    try {
      final entry = StringBuffer()
        ..writeln('--- ${DateTime.now().toIso8601String()} [$context]')
        ..writeln(error);
      if (stack != null) {
        entry.writeln(stack.toString().split('\n').take(12).join('\n'));
      }
      var existing = await file.exists() ? await file.readAsString() : '';
      existing += entry.toString();
      if (existing.length > _maxBytes) {
        existing = existing.substring(existing.length - _maxBytes);
      }
      await file.writeAsString(existing, flush: true);
    } catch (e) {
      debugPrint('[ErrorLog] no se pudo escribir: $e');
    }
  }

  static Future<String> read() async {
    final file = _file;
    if (file == null || !await file.exists()) return '';
    try {
      return await file.readAsString();
    } catch (_) {
      return '';
    }
  }

  static Future<void> clear() async {
    final file = _file;
    if (file != null && await file.exists()) await file.delete();
  }
}
