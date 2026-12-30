import 'dart:convert';
import 'dart:io';

import 'package:flutter_projects/api_structure/api_service.dart' show baseUrl;
import 'package:flutter_projects/main.dart' show navigatorKey;
import 'package:flutter_projects/services/session_guard.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

class GoogleCalendarAuthUrlResult {
  final String? authUrl;
  final int statusCode;
  final bool isNetworkError;

  const GoogleCalendarAuthUrlResult({
    this.authUrl,
    this.statusCode = 0,
    this.isNetworkError = false,
  });

  bool get isSuccess => authUrl != null && authUrl!.isNotEmpty;
  bool get isUnauthorized => SessionGuard.shouldForceRelogin(statusCode);
}

/// Conexión de Google Calendar del usuario autenticado.
///
/// Importante: el móvil NO guarda tokens de Google. El OAuth se completa en el
/// backend (que es quien obtiene el `refresh_token`) y el backend es la única
/// fuente de verdad del estado. Así los eventos de las tutorías se crean aunque
/// la app esté cerrada.
///
/// El consentimiento se abre siempre en el navegador del sistema usando el
/// mismo cliente web de Google que ya usa la web (el backend lo entrega a
/// través de `auth-url`). No se usa el SDK nativo: el client id es el de la
/// web y el backend es el único que puede refrescar el token.
class GoogleCalendarConnection {
  final bool connected;
  final bool needsReconnect;
  final String? calendarId;
  final String? calendarSummary;

  const GoogleCalendarConnection({
    required this.connected,
    this.needsReconnect = false,
    this.calendarId,
    this.calendarSummary,
  });

  static const GoogleCalendarConnection disconnected =
      GoogleCalendarConnection(connected: false, needsReconnect: false);

  /// Email o nombre con el que el tutor identifica su calendario.
  String? get displayName {
    final summary = calendarSummary?.trim();
    if (summary != null && summary.isNotEmpty) return summary;

    final id = calendarId?.trim();
    if (id != null && id.isNotEmpty) return id;

    return null;
  }

  factory GoogleCalendarConnection.fromStatus(Map<String, dynamic> data) {
    final rawInfo = data['calendar_info'];

    Map<String, dynamic>? info;
    if (rawInfo is Map<String, dynamic>) {
      info = rawInfo;
    } else if (rawInfo is Map) {
      info = Map<String, dynamic>.from(rawInfo);
    }

    final id = info?['id']?.toString();
    final summary = info?['summary']?.toString();

    final statusStr = data['status']?.toString().toLowerCase() ?? '';
    final needsReconnect =
        data['needs_reconnect'] == true || statusStr == 'needs_reconnect';

    return GoogleCalendarConnection(
      connected: data['connected'] == true && !needsReconnect,
      needsReconnect: needsReconnect,
      calendarId: (id != null && id.isNotEmpty) ? id : null,
      calendarSummary: (summary != null && summary.isNotEmpty) ? summary : null,
    );
  }
}

/// Servicio de Google Calendar.
///
/// Usa los endpoints públicos de la API de ClassGo (los mismos que usa el web):
///   GET  /api/google-calendar/auth-url  -> URL de consentimiento de Google
///   GET  /api/google-calendar/status    -> estado real de la conexión
///   POST /api/google-calendar/disconnect
///
/// El callback de Google apunta al backend, que canjea el `code`, guarda el
/// token (con refresh_token) y devuelve al app por el deep link
/// `classgo://calendar-success` / `classgo://calendar-error`.
class GoogleCalendarService {
  GoogleCalendarService._();

  static final GoogleCalendarService instance = GoogleCalendarService._();

  // Mismo backend que el resto de la app: si el token es de staging, el
  // calendario debe hablar con staging (y lo mismo en producción).
  static final String _baseUrl = baseUrl;
  static const Duration _timeout = Duration(seconds: 20);

  Map<String, String> _headers(String token) => {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      };

  /// Pide al backend la URL de autorización diferenciando 401 (sesión), red y error del servidor.
  Future<GoogleCalendarAuthUrlResult> requestAuthUrlDetailed(
      String token) async {
    try {
      final response = await http
          .get(
            Uri.parse('$_baseUrl/google-calendar/auth-url'),
            headers: _headers(token),
          )
          .timeout(_timeout);

      if (response.statusCode != 200) {
        return GoogleCalendarAuthUrlResult(statusCode: response.statusCode);
      }

      final body = jsonDecode(response.body);
      if (body is Map && body['success'] == true) {
        final url = body['auth_url'];
        if (url is String && url.isNotEmpty) {
          return GoogleCalendarAuthUrlResult(
            authUrl: url,
            statusCode: 200,
          );
        }
      }
      return GoogleCalendarAuthUrlResult(statusCode: response.statusCode);
    } on SocketException {
      return const GoogleCalendarAuthUrlResult(isNetworkError: true);
    } catch (_) {
      return const GoogleCalendarAuthUrlResult(isNetworkError: true);
    }
  }

  /// Pide al backend la URL de autorización de Google (compatibilidad).
  Future<String?> requestAuthUrl(String token) async {
    final res = await requestAuthUrlDetailed(token);
    return res.authUrl;
  }

  /// Abre la URL de consentimiento de Google en el navegador del sistema.
  ///
  /// Se usa el navegador (Custom Tabs / SFSafariViewController) y no un webview
  /// embebido porque Google rechaza el OAuth dentro de webviews.
  Future<bool> openAuthUrl(String authUrl) async {
    try {
      return await launchUrl(
        Uri.parse(authUrl),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }

  /// Consulta el estado real de la conexión en el backend.
  Future<GoogleCalendarConnection?> fetchStatus(String token) async {
    try {
      final response = await http
          .get(
            Uri.parse('$_baseUrl/google-calendar/status'),
            headers: _headers(token),
          )
          .timeout(_timeout);

      if (SessionGuard.shouldForceRelogin(response.statusCode)) {
        await SessionGuard.handleUnauthorized(navigatorKey.currentContext);
        return null;
      }

      if (response.statusCode != 200) return null;

      final body = jsonDecode(response.body);
      if (body is Map && body['success'] == true) {
        final data = body['data'];
        if (data is Map<String, dynamic>) {
          return GoogleCalendarConnection.fromStatus(data);
        }
        if (data is Map) {
          return GoogleCalendarConnection.fromStatus(
            Map<String, dynamic>.from(data),
          );
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Desconecta el calendario (borra el token guardado en el backend).
  Future<bool> disconnect(String token) async {
    try {
      final response = await http
          .post(
            Uri.parse('$_baseUrl/google-calendar/disconnect'),
            headers: _headers(token),
          )
          .timeout(_timeout);

      if (response.statusCode != 200) return false;

      final body = jsonDecode(response.body);
      return body is Map && body['success'] == true;
    } catch (_) {
      return false;
    }
  }
}
