import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Guarda las imágenes en la carpeta de documentos de la app y las referencia
/// solo por **nombre de archivo**.
///
/// En iOS la ruta absoluta de esa carpeta cambia al reinstalar o actualizar la
/// app (cambia el UUID del contenedor), así que guardar rutas absolutas hacía
/// que las fotos "desaparecieran". Las rutas antiguas se migran al cargar.
abstract final class ImageStorage {
  static String? _dir;

  /// Carpeta de documentos, o `null` si no está disponible (tests, web).
  static String? get directory => _dir;

  static Future<void> init() async {
    if (kIsWeb || _dir != null) return;
    try {
      _dir = (await getApplicationDocumentsDirectory()).path;
    } catch (error) {
      debugPrint('[ImageStorage] sin carpeta de documentos: $error');
    }
  }

  @visibleForTesting
  static void debugSetDirectory(String? dir) => _dir = dir;

  static bool isAsset(String? path) =>
      path != null && path.startsWith('assets/');

  /// Archivo real de una imagen guardada, o `null` si es un asset o vacía.
  static File? fileFor(String? stored) {
    if (stored == null || stored.isEmpty || isAsset(stored) || kIsWeb) {
      return null;
    }
    if (_isAbsolute(stored)) return File(stored);
    final dir = _dir;
    return File(dir == null ? stored : '$dir/$stored');
  }

  /// Copia [sourcePath] dentro de la carpeta de la app y devuelve el nombre.
  static Future<String> importFile(
    String sourcePath, {
    required String prefix,
  }) async {
    final ext = _extension(sourcePath) ?? 'jpg';
    final name = uniqueName(prefix, ext);
    await File(sourcePath).copy(_target(name));
    return name;
  }

  /// Escribe [bytes] en la carpeta de la app con el nombre [name].
  static Future<String> writeBytes(Uint8List bytes, String name) async {
    await File(_target(name)).writeAsBytes(bytes, flush: true);
    return name;
  }

  static String uniqueName(String prefix, String ext) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}.$ext';

  /// Borra una imagen guardada. Ignora assets y archivos inexistentes.
  static Future<void> delete(String? stored) async {
    final file = fileFor(stored);
    if (file == null) return;
    try {
      if (await file.exists()) await file.delete();
    } catch (error) {
      debugPrint('[ImageStorage] no se pudo borrar $stored: $error');
    }
  }

  /// Convierte una ruta absoluta antigua en nombre relativo si el archivo
  /// existe en la carpeta actual de la app.
  static String? migrate(String? stored) =>
      migrateStoredPath(stored, _dir, (path) => File(path).existsSync());

  static String _target(String name) {
    final dir = _dir;
    if (dir == null) {
      throw StateError('La carpeta de la app no está disponible.');
    }
    return '$dir/$name';
  }
}

bool _isAbsolute(String path) =>
    path.startsWith('/') || RegExp(r'^[A-Za-z]:[\\/]').hasMatch(path);

String? _extension(String path) {
  final name = baseName(path);
  final dot = name.lastIndexOf('.');
  if (dot <= 0 || dot == name.length - 1) return null;
  return name.substring(dot + 1).toLowerCase();
}

String baseName(String path) => path.split(RegExp(r'[\\/]')).last;

/// Lógica pura de migración de rutas (testeable).
String? migrateStoredPath(
  String? stored,
  String? docsDir,
  bool Function(String path) exists,
) {
  if (stored == null || stored.isEmpty) return null;
  if (stored.startsWith('assets/') || !_isAbsolute(stored)) return stored;
  if (docsDir == null) return stored;
  final name = baseName(stored);
  if (name.isEmpty) return stored;
  return exists('$docsDir/$name') ? name : stored;
}
