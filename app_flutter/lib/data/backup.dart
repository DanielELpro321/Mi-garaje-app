import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../models/models.dart';
import 'image_storage.dart';

/// Respaldo completo en un único archivo JSON: datos + imágenes en base64.
abstract final class GarageBackup {
  static const format = 'mi_garaje_backup';
  static const version = 1;

  static String fileName(DateTime now) =>
      'mi_garaje_respaldo_${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}.json';

  static Future<Uint8List> export(GarageData data) async {
    final files = <String, String>{};
    for (final path in data.imagePaths.toSet()) {
      final file = ImageStorage.fileFor(path);
      if (file == null || !await file.exists()) continue;
      files[baseName(path)] = base64Encode(await file.readAsBytes());
    }
    final payload = {
      'format': format,
      'version': version,
      'createdAt': DateTime.now().toIso8601String(),
      'data': data.toJson(),
      'files': files,
    };
    return Uint8List.fromList(utf8.encode(jsonEncode(payload)));
  }

  /// Lee un respaldo, escribe sus imágenes y devuelve los datos.
  /// Lanza [FormatException] si el archivo no es un respaldo válido.
  static Future<GarageData> import(Uint8List bytes) async {
    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(bytes));
    } catch (_) {
      throw const FormatException('El archivo no es un respaldo de Mi Garaje.');
    }
    if (decoded is! Map || decoded['format'] != format) {
      throw const FormatException('El archivo no es un respaldo de Mi Garaje.');
    }
    final rawData = decoded['data'];
    if (rawData is! Map) {
      throw const FormatException('El respaldo no contiene datos.');
    }
    final data = GarageData.fromJson(Map<String, dynamic>.from(rawData));

    final files = decoded['files'];
    if (files is Map) {
      for (final entry in files.entries) {
        final name = baseName('${entry.key}');
        if (name.isEmpty || name.startsWith('.')) continue;
        final value = entry.value;
        if (value is! String) continue;
        await ImageStorage.writeBytes(base64Decode(value), name);
      }
    }

    // Las rutas siempre se guardan como nombre de archivo.
    String? normalize(String? path) =>
        path == null || ImageStorage.isAsset(path) ? path : baseName(path);
    for (final v in data.vehicles) {
      v.imagePath = normalize(v.imagePath);
    }
    for (final d in data.documents) {
      d.imagePath = normalize(d.imagePath);
    }
    data.avatarPath = normalize(data.avatarPath);
    return data;
  }

  static Future<Uint8List> readFile(String path) => File(path).readAsBytes();
}
