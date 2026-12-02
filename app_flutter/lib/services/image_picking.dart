import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';

import '../data/image_storage.dart';
import 'background_remover.dart';
import 'error_log.dart';

enum ImageOrigin { gallery, camera, files }

enum ImagePurpose {
  /// Foto de la moto: se le quita el fondo.
  vehicle,

  /// Foto del SOAT / tecnomecánica.
  document,

  /// Foto de perfil (sin quitar el fondo).
  avatar,
}

extension on ImagePurpose {
  String get prefix => switch (this) {
    ImagePurpose.vehicle => 'vehicle',
    ImagePurpose.document => 'doc',
    ImagePurpose.avatar => 'avatar',
  };

  /// Lado máximo de la foto. Limitarlo evita decodificar fotos de 12 MP
  /// (48 MB en memoria) que pueden hacer que iOS cierre la app.
  double get maxSide => switch (this) {
    ImagePurpose.vehicle => 1600,
    ImagePurpose.document => 2000,
    ImagePurpose.avatar => 800,
  };
}

/// Elige una imagen desde [origin], la copia a la carpeta de la app y (si es
/// la moto) intenta quitarle el fondo. Devuelve el nombre guardado o `null`
/// si el usuario canceló. Lanza la excepción si algo falla.
Future<String?> pickAndStoreImage(
  ImageOrigin origin,
  ImagePurpose purpose,
) async {
  final sourcePath = switch (origin) {
    ImageOrigin.gallery => await _pickWithImagePicker(
      ImageSource.gallery,
      purpose,
    ),
    ImageOrigin.camera => await _pickWithImagePicker(
      ImageSource.camera,
      purpose,
    ),
    ImageOrigin.files => await _pickWithFilePicker(),
  };
  if (sourcePath == null) return null;

  final stored = await ImageStorage.importFile(
    sourcePath,
    prefix: purpose.prefix,
  );
  if (purpose != ImagePurpose.vehicle) return stored;

  // Quitar el fondo; si falla se conserva la foto original.
  try {
    final file = ImageStorage.fileFor(stored)!;
    final png = await removeBackgroundPng(await file.readAsBytes());
    if (png == null) return stored;
    final processed = await ImageStorage.writeBytes(
      png,
      ImageStorage.uniqueName(purpose.prefix, 'png'),
    );
    await ImageStorage.delete(stored);
    return processed;
  } catch (error, stack) {
    await ErrorLog.record(error, stack, context: 'quitar-fondo');
    return stored;
  }
}

Future<String?> _pickWithImagePicker(
  ImageSource source,
  ImagePurpose purpose,
) async {
  final picked = await ImagePicker().pickImage(
    source: source,
    maxWidth: purpose.maxSide,
    maxHeight: purpose.maxSide,
    imageQuality: 88,
    requestFullMetadata: false,
  );
  return picked?.path;
}

Future<String?> _pickWithFilePicker() async {
  final file = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: const ['png', 'jpg', 'jpeg', 'heic', 'heif', 'webp'],
  );
  final path = file?.path;
  if (path == null || !File(path).existsSync()) return null;
  return path;
}
