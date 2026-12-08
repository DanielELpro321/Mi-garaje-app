import 'package:flutter/material.dart';

import '../services/error_log.dart';
import '../services/image_picking.dart';
import '../services/maintenance_voice.dart';
import '../state/garage_controller.dart';
import '../theme/app_colors.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';

/// Lo que comparten pantallas y diálogos: el controlador, la navegación,
/// los mensajes y la selección de imágenes.
///
/// Los flujos concretos (agregar moto, subir SOAT...) están como extensiones
/// en `lib/dialogs/`.
class AppActions {
  AppActions({
    required this.controller,
    required this.navigatorKey,
    required this.goToTab,
  });

  final GarageController controller;
  final GlobalKey<NavigatorState> navigatorKey;
  final ValueChanged<int> goToTab;
  final voiceController = MaintenanceVoiceController();

  NavigatorState get _navigator {
    final navigator = navigatorKey.currentState;
    if (navigator == null) {
      throw StateError('La navegación todavía no está disponible.');
    }
    return navigator;
  }

  void message(String text, {bool isError = false}) {
    final context = navigatorKey.currentContext;
    if (context == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          backgroundColor: isError ? AppColors.red : AppColors.surface2,
        ),
      );
  }

  /// Abre un diálogo con la animación de vidrio y espera a que termine de
  /// cerrarse (evita abrir otro selector mientras el anterior se cierra).
  Future<T?> showGlassDialog<T>({required WidgetBuilder builder}) async {
    final route = PageRouteBuilder<T>(
      opaque: false,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: .52),
      barrierLabel: 'Cerrar',
      transitionDuration: const Duration(milliseconds: 300),
      reverseTransitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (context, animation, secondaryAnimation) => builder(context),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: .94, end: 1).animate(curved),
            child: child,
          ),
        );
      },
    );
    final result = await _navigator.push<T>(route);
    await route.completed;
    return result;
  }

  Future<bool> confirm(
    String title,
    String body, {
    String confirmLabel = 'Eliminar',
  }) async =>
      await showGlassDialog<bool>(
        builder: (context) => GlassDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(confirmLabel),
            ),
          ],
        ),
      ) ??
      false;

  /// Ejecuta [action] mostrando el error si falla (y guardándolo en el
  /// registro de errores) y [success] si termina bien.
  Future<bool> run(
    Future<void> Function() action, {
    String? success,
    String errorPrefix = 'Error al guardar',
  }) async {
    try {
      await action();
      if (success != null) message(success);
      return true;
    } catch (error, stack) {
      await ErrorLog.record(error, stack, context: errorPrefix);
      message('$errorPrefix: $error', isError: true);
      return false;
    }
  }

  /// Pregunta de dónde sacar la imagen y la guarda. Devuelve el nombre del
  /// archivo guardado o `null` si se canceló o falló (con mensaje).
  Future<String?> pickImage(ImagePurpose purpose) async {
    final origin = await showGlassDialog<ImageOrigin>(
      builder: (context) => GlassDialog(
        title: Text(switch (purpose) {
          ImagePurpose.vehicle => 'Foto de la moto',
          ImagePurpose.document => 'Foto del documento',
          ImagePurpose.avatar => 'Foto de perfil',
        }),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _originTile(
              context,
              ImageOrigin.gallery,
              Icons.photo_library_rounded,
              'Galería',
            ),
            _originTile(
              context,
              ImageOrigin.camera,
              Icons.photo_camera_rounded,
              'Cámara',
            ),
            _originTile(
              context,
              ImageOrigin.files,
              Icons.folder_open_rounded,
              'Archivos',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
        ],
      ),
    );
    if (origin == null) return null;
    if (purpose == ImagePurpose.vehicle) message('Procesando imagen...');
    try {
      final stored = await pickAndStoreImage(origin, purpose);
      if (purpose == ImagePurpose.vehicle) {
        final context = navigatorKey.currentContext;
        if (context != null && context.mounted) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
        }
      }
      return stored;
    } catch (error, stack) {
      await ErrorLog.record(error, stack, context: 'elegir-imagen');
      message(
        'No se pudo cargar la imagen. Intenta con otra foto. ($error)',
        isError: true,
      );
      return null;
    }
  }

  Widget _originTile(
    BuildContext context,
    ImageOrigin origin,
    IconData icon,
    String label,
  ) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(icon, color: AppColors.accentBright),
    title: Text(label),
    onTap: () => Navigator.pop(context, origin),
  );

  Future<void> viewImage(String path) => showGlassDialog<void>(
    builder: (context) => Dialog(
      backgroundColor: Colors.transparent,
      child: Stack(
        children: [
          InteractiveViewer(
            child: StoredImage(
              path,
              cacheWidth: 2000,
              fallback: const Padding(
                padding: EdgeInsets.all(40),
                child: Text(
                  'No se encontró la imagen.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: IconButton(
              icon: const Icon(Icons.close_rounded, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ],
      ),
    ),
  );
}
