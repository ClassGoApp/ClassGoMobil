import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:in_app_update/in_app_update.dart';

enum AppUpdateMode {
  none,
  flexible,
  immediate,
}

/// Servicio oficial de actualizaciones In-App de Google Play Store (Play Core).
///
/// Reglas de prioridad (`in_app_update_priority` enviada por Fastlane):
/// - 0..1: silenciosa (no muestra aviso).
/// - 2..3: actualización flexible (opcional, con UI nativa de Google Play).
/// - 4..5: actualización inmediata (obligatoria, con UI nativa de Google Play).
class AppUpdateService {
  static bool _checkedThisSession = false;

  /// Función pura testeable con `flutter test` para decidir el tipo de actualización.
  static AppUpdateMode resolveUpdateMode({
    required bool updateAvailable,
    required int priority,
    required bool immediateAllowed,
    required bool flexibleAllowed,
  }) {
    if (!updateAvailable || priority <= 1) {
      return AppUpdateMode.none;
    }

    if (priority >= 4) {
      if (immediateAllowed) return AppUpdateMode.immediate;
      if (flexibleAllowed) return AppUpdateMode.flexible;
      return AppUpdateMode.none;
    }

    // Prioridad 2 o 3 -> aviso opcional (flexible)
    if (flexibleAllowed) return AppUpdateMode.flexible;
    return AppUpdateMode.none;
  }

  /// Verifica en Google Play si existe una actualización disponible.
  /// Solo se ejecuta en Android Release (en debug/ADB o iOS se omite sin errores).
  static Future<void> checkForUpdate({bool force = false}) async {
    if (kIsWeb || !Platform.isAndroid || !kReleaseMode) {
      return;
    }
    if (_checkedThisSession && !force) {
      return;
    }
    _checkedThisSession = true;

    try {
      final info = await InAppUpdate.checkForUpdate();
      final isAvailable =
          info.updateAvailability == UpdateAvailability.updateAvailable;
      final priority = info.updatePriority;

      final mode = resolveUpdateMode(
        updateAvailable: isAvailable,
        priority: priority,
        immediateAllowed: info.immediateUpdateAllowed,
        flexibleAllowed: info.flexibleUpdateAllowed,
      );

      debugPrint(
        '🔄 [AppUpdate] availability=${info.updateAvailability} '
        'priority=$priority mode=$mode',
      );

      if (mode == AppUpdateMode.immediate) {
        await InAppUpdate.performImmediateUpdate();
      } else if (mode == AppUpdateMode.flexible) {
        final result = await InAppUpdate.startFlexibleUpdate();
        if (result == AppUpdateResult.success) {
          await InAppUpdate.completeFlexibleUpdate();
        }
      }
    } catch (e) {
      // Nunca bloquear la app si el dispositivo no tiene Play Store o está sin red
      debugPrint('⚠️ [AppUpdate] Verificación omitida: $e');
    }
  }
}
