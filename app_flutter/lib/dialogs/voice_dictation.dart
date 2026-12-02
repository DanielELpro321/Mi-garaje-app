import 'dart:async';

import 'package:flutter/material.dart';

import '../services/maintenance_voice.dart';
import '../theme/app_colors.dart';
import '../widgets/glass.dart';

enum VoiceState { idle, listening, processing, ready, error, permissionDenied }

/// Lógica de dictado compartida por los diálogos de combustible y
/// mantenimiento: permisos, escucha, fin por pausa y errores.
mixin VoiceDictation<T extends StatefulWidget> on State<T> {
  MaintenanceVoiceController get voiceController;

  VoiceState voiceState = VoiceState.idle;
  String voiceMessage = '';
  String latestTranscript = '';
  bool _handledTranscript = false;

  String get listeningMessage => 'Escuchando... Pulsa el botón para terminar.';
  String get idleButtonLabel => 'Dictar';

  /// Rellena el formulario con lo dictado. Devuelve si se entendió lo
  /// esencial y el mensaje a mostrar.
  ({bool ok, String message}) interpretTranscript(String words);

  void startVoiceOnOpen(bool start) {
    if (!start) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(toggleDictation());
    });
  }

  void disposeVoice() {
    voiceController.clearListeners();
    if (voiceController.isListening) unawaited(voiceController.cancel());
  }

  Future<void> toggleDictation() async {
    if (voiceState == VoiceState.listening) {
      setState(() {
        voiceState = VoiceState.processing;
        voiceMessage = 'Procesando el dictado...';
      });
      try {
        await voiceController.stop();
        await _finishAfterPause();
      } catch (error) {
        _showVoiceError('No se pudo detener el reconocimiento: $error');
      }
      return;
    }

    _handledTranscript = false;
    latestTranscript = '';
    setState(() {
      voiceState = VoiceState.processing;
      voiceMessage = 'Solicitando acceso al micrófono...';
    });

    try {
      final available = await voiceController.initialize(
        onStatus: _onVoiceStatus,
        onError: _onVoiceError,
      );
      if (!mounted) return;
      if (!available) {
        setState(() {
          voiceState = VoiceState.permissionDenied;
          voiceMessage = 'No se concedió el permiso o el reconocimiento de voz no está disponible. Revisa los permisos en Ajustes.';
        });
        return;
      }

      final localeId = await voiceController.spanishLocaleId();
      if (!mounted) return;
      if (localeId == null) {
        setState(() {
          voiceState = VoiceState.error;
          voiceMessage = 'El dispositivo no tiene reconocimiento de voz en español disponible.';
        });
        return;
      }

      setState(() {
        voiceState = VoiceState.listening;
        voiceMessage = listeningMessage;
      });
      await voiceController.listen(
        localeId: localeId,
        onResult: _onVoiceResult,
      );
    } catch (error) {
      _showVoiceError('No se pudo iniciar el reconocimiento de voz: $error');
    }
  }

  void _onVoiceStatus(String status) {
    if (!mounted) return;
    if (status == 'listening') {
      setState(() {
        voiceState = VoiceState.listening;
        voiceMessage = listeningMessage;
      });
    } else if ((status == 'notListening' || status == 'done') &&
        voiceState == VoiceState.listening) {
      setState(() {
        voiceState = VoiceState.processing;
        voiceMessage = 'Procesando el dictado...';
      });
      unawaited(_finishAfterPause());
    }
  }

  void _onVoiceResult(String words, bool isFinal) {
    if (!mounted || _handledTranscript) return;
    setState(() => latestTranscript = words);
    if (isFinal && words.trim().isNotEmpty) _applyTranscript(words);
  }

  Future<void> _finishAfterPause() async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted || _handledTranscript) return;
    if (latestTranscript.trim().isEmpty) {
      setState(() {
        voiceState = VoiceState.error;
        voiceMessage = 'No se detectó voz. Intenta dictar de nuevo.';
      });
      return;
    }
    _applyTranscript(latestTranscript);
  }

  void _applyTranscript(String words) {
    if (_handledTranscript) return;
    _handledTranscript = true;
    final result = interpretTranscript(words);
    setState(() {
      voiceState = result.ok ? VoiceState.ready : VoiceState.error;
      voiceMessage = result.message;
    });
  }

  void _onVoiceError(String error) {
    final normalized = error.toLowerCase();
    final isPermissionError =
        normalized.contains('permission') ||
        normalized.contains('denied') ||
        normalized.contains('not_authorized') ||
        normalized.contains('insufficient');
    final message = isPermissionError
        ? 'Permiso de micrófono o reconocimiento denegado. Actívalo en Ajustes para dictar.'
        : normalized.contains('no_match')
        ? 'No se entendió el dictado. Intenta de nuevo.'
        : 'Error de reconocimiento de voz: $error';
    _showVoiceError(message, permissionDenied: isPermissionError);
  }

  void _showVoiceError(String message, {bool permissionDenied = false}) {
    if (!mounted) return;
    setState(() {
      voiceState = permissionDenied
          ? VoiceState.permissionDenied
          : VoiceState.error;
      voiceMessage = message;
    });
  }

  Color get _voiceColor => switch (voiceState) {
    VoiceState.listening ||
    VoiceState.permissionDenied ||
    VoiceState.error => AppColors.red,
    VoiceState.ready => AppColors.green,
    VoiceState.processing || VoiceState.idle => AppColors.muted,
  };

  IconData get _voiceIcon => switch (voiceState) {
    VoiceState.listening => Icons.stop_rounded,
    VoiceState.processing => Icons.hourglass_top_rounded,
    VoiceState.ready => Icons.check_circle_outline_rounded,
    VoiceState.permissionDenied => Icons.mic_off_rounded,
    VoiceState.error => Icons.error_outline_rounded,
    VoiceState.idle => Icons.mic_none_rounded,
  };

  String get _voiceButtonLabel => switch (voiceState) {
    VoiceState.listening => 'Detener dictado',
    VoiceState.processing => 'Procesando dictado',
    VoiceState.ready => 'Volver a dictar',
    VoiceState.permissionDenied || VoiceState.error => 'Reintentar dictado',
    VoiceState.idle => idleButtonLabel,
  };

  Widget buildVoicePanel() => Glass(
    radius: 18,
    tint: AppColors.surface2,
    opacity: .55,
    borderAlpha: .12,
    padding: const EdgeInsets.all(12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Registro por voz',
                style: TextStyle(
                  color: _voiceColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton.filled(
              tooltip: _voiceButtonLabel,
              onPressed: voiceState == VoiceState.processing
                  ? null
                  : toggleDictation,
              style: IconButton.styleFrom(
                backgroundColor: voiceState == VoiceState.listening
                    ? AppColors.red
                    : AppColors.line,
                foregroundColor: Colors.white,
              ),
              icon: Icon(_voiceIcon),
            ),
          ],
        ),
        if (voiceState == VoiceState.processing)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: LinearProgressIndicator(minHeight: 3),
          ),
        Text(voiceMessage, style: TextStyle(color: _voiceColor, fontSize: 12)),
        if (latestTranscript.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            'Escuchado: “$latestTranscript”',
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        ],
      ],
    ),
  );
}
