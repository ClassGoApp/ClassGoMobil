import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_projects/api_structure/api_service.dart' show baseUrl;
import 'package:flutter_projects/base_components/custom_snack_bar.dart';
import 'package:flutter_projects/main.dart' show navigatorKey;
import 'package:flutter_projects/provider/auth_provider.dart';
import 'package:flutter_projects/view/auth/login_screen.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

/// Guardia centralizado de sesiones móviles (Historia 1).
///
/// Evita el estado de "sesión fantasma": si un token fue revocado (401 real),
/// limpia la sesión local de una sola vez (con debounce) y lleva al usuario
/// limpiamente al Login. Nunca cierra sesión por errores de red, timeouts ni 500.
class SessionGuard {
  static DateTime? _lastHandledAt;

  /// Función pura testeable: solo HTTP 401 indica token revocado/inválido.
  static bool shouldForceRelogin(int statusCode) {
    return statusCode == 401;
  }

  /// Verifica en segundo plano si el token almacenado sigue vigente en el servidor.
  /// Ante errores de red/timeout devuelve `true` para jamás expulsar usuarios offline.
  static Future<bool> verifySessionInBackground(String token) async {
    if (token.trim().isEmpty) return false;

    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/session/status'),
            headers: {
              'Authorization': 'Bearer $token',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 8));

      if (shouldForceRelogin(response.statusCode)) {
        debugPrint(
            '🔐 [SessionGuard] Token revocado/inválido (401) al validar sesión.');
        await handleUnauthorized(navigatorKey.currentContext);
        return false;
      }

      return true;
    } catch (e) {
      // Sin internet o timeout: nunca cerrar sesión localmente
      debugPrint('ℹ️ [SessionGuard] Validación omitida por red: $e');
      return true;
    }
  }

  /// Maneja un 401 real de forma centralizada (con debounce de 3s para evitar
  /// múltiples navegaciones o toasts simultáneos).
  static Future<void> handleUnauthorized(
    BuildContext? context, {
    String? customMessage,
  }) async {
    final now = DateTime.now();
    if (_lastHandledAt != null &&
        now.difference(_lastHandledAt!) < const Duration(seconds: 3)) {
      return;
    }
    _lastHandledAt = now;

    final ctx = context ?? navigatorKey.currentContext;
    if (ctx == null) return;

    try {
      final authProvider = Provider.of<AuthProvider>(ctx, listen: false);
      await authProvider.expireSessionLocally();
    } catch (e) {
      debugPrint('⚠️ [SessionGuard] Error limpiando AuthProvider: $e');
    }

    final navState = navigatorKey.currentState;
    if (navState != null) {
      navState.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => LoginScreen()),
        (route) => false,
      );
    }

    final toastCtx = navigatorKey.currentContext ?? ctx;
    if (toastCtx.mounted) {
      CustomToast.show(
        toastCtx,
        customMessage ?? 'Tu sesión fue cerrada. Inicia sesión nuevamente.',
        isSuccess: false,
        isWarning: true,
        duration: const Duration(seconds: 4),
      );
    }
  }
}
