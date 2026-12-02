import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

class LoadResult {
  const LoadResult(this.data, {this.notice});

  final GarageData data;

  /// Mensaje para el usuario si hubo que recuperar datos.
  final String? notice;
}

/// Persistencia local en `shared_preferences` (JSON).
///
/// Antes de sobrescribir guarda la versión anterior en [backupKey]; si el JSON
/// principal se corrompe se recupera de ahí en vez de dejar la app trabada.
class GarageStore {
  static const dataKey = 'mi_garaje_data_v1';
  static const backupKey = 'mi_garaje_data_v1_backup';
  static const corruptPrefix = 'mi_garaje_data_v1_corrupt_';

  static GarageData decode(String raw) =>
      GarageData.fromJson(jsonDecode(raw) as Map<String, dynamic>);

  static bool _isValid(String raw) {
    try {
      decode(raw);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<LoadResult> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(dataKey);
    if (raw == null) return LoadResult(GarageData());
    try {
      return LoadResult(decode(raw));
    } catch (_) {
      // Conservar el contenido dañado por si se puede rescatar a mano.
      await prefs.setString(
        '$corruptPrefix${DateTime.now().millisecondsSinceEpoch}',
        raw,
      );
      final backup = prefs.getString(backupKey);
      if (backup != null && _isValid(backup)) {
        await prefs.setString(dataKey, backup);
        return LoadResult(
          decode(backup),
          notice: 'Se recuperó la última copia de tus datos.',
        );
      }
      await prefs.remove(dataKey);
      return LoadResult(
        GarageData(),
        notice: 'Los datos guardados estaban dañados. Puedes restaurar un respaldo desde Perfil.',
      );
    }
  }

  Future<void> save(GarageData data) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(data.toJson());
    final previous = prefs.getString(dataKey);
    if (previous != null && previous != encoded && _isValid(previous)) {
      await prefs.setString(backupKey, previous);
    }
    final saved = await prefs.setString(dataKey, encoded);
    if (!saved) throw StateError('El teléfono no pudo guardar los cambios.');
  }
}
