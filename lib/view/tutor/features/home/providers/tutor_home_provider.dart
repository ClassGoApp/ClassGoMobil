import 'dart:async';
import 'dart:convert';
import 'package:flutter_projects/models/booking_status.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:audioplayers/audioplayers.dart';

import 'package:flutter_projects/provider/auth_provider.dart';
import 'package:flutter_projects/api_structure/api_service.dart';
import 'package:flutter_projects/styles/app_styles.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class TutorHomeProvider extends ChangeNotifier {
  bool _disposed = false;

  bool isAvailable = true;
  bool isLoading = false;
  List<Map<String, dynamic>>? nextBooking = [];

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  String? profileImageUrl;
  bool isLoadingProfileImage = false;

  bool showVerifiedBanner = false;
  Timer? _verifiedBannerTimer;

  Future<void> showVerifiedBannerBriefly() async {
    final prefs = await SharedPreferences.getInstance();
    const shownKey = 'verified_banner_shown';
    if (prefs.getBool(shownKey) == true) return;
    await prefs.setBool(shownKey, true);
    showVerifiedBanner = true;
    notifyListeners();
    _verifiedBannerTimer?.cancel();
    _verifiedBannerTimer = Timer(const Duration(seconds: 7), () {
      showVerifiedBanner = false;
      notifyListeners();
    });
  }

  void dismissVerifiedBanner() {
    _verifiedBannerTimer?.cancel();
    showVerifiedBanner = false;
    notifyListeners();
  }

  // NUEVO: Estado para solicitudes de tutoría pendientes (desde notificaciones)
  Map<String, dynamic>? pendingTutoringRequest;
  List<Map<String, dynamic>> pendingFlexibleRequests =
      []; // Lista de solicitudes con horario flexible
  Map<String, dynamic>? get pendingFlexibleRequest =>
      pendingFlexibleRequests.isNotEmpty ? pendingFlexibleRequests.first : null;
  DateTime? requestTime;
  DateTime? confirmationStartTime;
  DateTime? tutoringTimerStartTime; // Global timer start time
  bool isRequestRejected = false; // Nueva flag para tutor_rechazado
  bool isRequestChosen = false; // Nueva flag para tutor_aceptado
  bool isTutoringReady = false; // Nueva flag para tutoria_lista
  String? activeMeetLink; // Enlace para unirse a la clase
  Timer? _expirationTimer;

  bool get isRequestExpired {
    if (requestTime == null) return false;
    final difference = DateTime.now().difference(requestTime!);
    return difference.inMinutes >= 5;
  }

  void setConfirmationStartTime(DateTime? time) {
    confirmationStartTime = time;
    notifyListeners();
  }

  void startTutoringTimer() {
    tutoringTimerStartTime = DateTime.now();
    notifyListeners();
  }

  void resetTutoringTimer() {
    tutoringTimerStartTime = DateTime.now();
    notifyListeners();
  }

  void setPendingTutoringRequest(Map<String, dynamic>? data) {
    _expirationTimer?.cancel();
    pendingTutoringRequest = data;
    requestTime = DateTime.now();

    // Iniciamos un temporizador que refresca cada minuto para actualizar el estado "Expirado"
    // y finalmente limpia la solicitud a los 7 minutos
    _expirationTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      if (pendingTutoringRequest == null) {
        timer.cancel();
        return;
      }

      final difference = DateTime.now().difference(requestTime!);
      if (difference.inMinutes >= 7) {
        clearPendingRequest();
        timer.cancel();
      } else {
        notifyListeners(); // Actualiza la UI para mostrar "Expirado" si ya pasaron 5 min
      }
    });

    notifyListeners();
  }

  void clearPendingRequest() {
    _expirationTimer?.cancel();
    _verifiedBannerTimer?.cancel();
    pendingTutoringRequest = null;
    requestTime = null;
    confirmationStartTime = null;
    isRequestRejected = false;
    isRequestChosen = false;
    isTutoringReady = false;
    activeMeetLink = null;
    showVerifiedBanner = false;
    notifyListeners();
  }

  String? _extractTokenFromData(Map<String, dynamic> data) {
    var decodificado = data['data_tutor'];
    if (decodificado != null) {
      if (decodificado is String) {
        try {
          var parsed = jsonDecode(decodificado);
          if (parsed is String) parsed = jsonDecode(parsed);
          decodificado = parsed;
        } catch (_) {}
      }
      if (decodificado is Map) {
        final t = decodificado['token']?.toString() ??
            decodificado['accept_token']?.toString();
        if (t != null && t.isNotEmpty) return t;
      }
    }
    return data['token']?.toString() ?? data['accept_token']?.toString();
  }

  static const String _flexibleRequestsStorageKey =
      'cached_pending_flexible_requests';

  Future<void> savePendingFlexibleRequestsToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = jsonEncode(pendingFlexibleRequests);
      await prefs.setString(_flexibleRequestsStorageKey, jsonStr);
    } catch (e) {
      print('Error guardando solicitudes flexibles en storage: $e');
    }
  }

  Future<void> loadPendingFlexibleRequestsFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      final jsonStr = prefs.getString(_flexibleRequestsStorageKey);
      print(
          '🔍 [TutorHomeProvider] Leyendo $_flexibleRequestsStorageKey. Valor: $jsonStr');
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(jsonStr);
        pendingFlexibleRequests = decoded
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
        print(
            '✅ [TutorHomeProvider] Cargadas ${pendingFlexibleRequests.length} solicitudes flexibles');
        notifyListeners();
      } else {
        print(
            '⚠️ [TutorHomeProvider] No hay solicitudes flexibles guardadas en SharedPreferences');
      }
    } catch (e) {
      print('❌ [TutorHomeProvider] Error cargando solicitudes de storage: $e');
    }
  }

  void addPendingFlexibleRequest(Map<String, dynamic> data) {
    final newToken = _extractTokenFromData(data);

    // Si ya existe una solicitud con el mismo token, la removemos primero
    if (newToken != null && newToken.isNotEmpty) {
      pendingFlexibleRequests
          .removeWhere((req) => _extractTokenFromData(req) == newToken);
    }

    // Insertamos la nueva notificación al inicio para que aparezca primera
    pendingFlexibleRequests.insert(0, data);
    savePendingFlexibleRequestsToStorage();
    print(
        '📩 [TutorHomeProvider] Agregada solicitud flexible. Total activas: ${pendingFlexibleRequests.length}');
    notifyListeners();
  }

  void setPendingFlexibleRequest(Map<String, dynamic>? data) {
    if (data != null) {
      addPendingFlexibleRequest(data);
    }
  }

  void removePendingFlexibleRequest(Map<String, dynamic> data) {
    final targetToken = _extractTokenFromData(data);
    if (targetToken != null && targetToken.isNotEmpty) {
      pendingFlexibleRequests
          .removeWhere((req) => _extractTokenFromData(req) == targetToken);
    } else {
      pendingFlexibleRequests.remove(data);
    }
    savePendingFlexibleRequestsToStorage();
    print(
        '🗑️ [TutorHomeProvider] Removida solicitud flexible. Restantes: ${pendingFlexibleRequests.length}');
    notifyListeners();
  }

  void clearPendingFlexibleRequest() {
    pendingFlexibleRequests.clear();
    savePendingFlexibleRequestsToStorage();
    notifyListeners();
  }

  void removePendingFlexibleRequestByToken(String? token) {
    if (token == null || token.isEmpty) return;
    final int before = pendingFlexibleRequests.length;
    pendingFlexibleRequests
        .removeWhere((req) => _extractTokenFromData(req) == token);
    if (pendingFlexibleRequests.length != before) {
      savePendingFlexibleRequestsToStorage();
      print(
          '🗑️ [TutorHomeProvider] Removida solicitud flexible por token. '
          'Restantes: ${pendingFlexibleRequests.length}');
      notifyListeners();
    }
  }

  void setRequestRejected(bool rejected) {
    isRequestRejected = rejected;
    notifyListeners();
  }

  void setRequestChosen(bool chosen) {
    isRequestChosen = chosen;
    notifyListeners();
  }

  void setTutoringReady(String? link) {
    activeMeetLink = link;
    isTutoringReady = true;
    isRequestChosen = false; // Ya no es solo "elegido", ahora está lista
    notifyListeners();
  }

  /// Sincroniza la bandeja real de solicitudes directas desde BD (`GET /api/tutor-requests`).
  /// Reemplaza la dependencia exclusiva de SharedPreferences y limpia solicitudes ya cerradas/pagadas.
  Future<void> syncPendingFlexibleRequestsFromApi(BuildContext context) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;
      if (token == null || token.isEmpty) return;

      final response = await getTutorRequests(
        token,
        role: 'tutor',
        actionable: true,
      );

      if (_disposed) return;

      if (response['success'] == true && response['requests'] is List) {
        final List<dynamic> apiRows = response['requests'] as List<dynamic>;
        pendingFlexibleRequests = apiRows
            .whereType<Map>()
            .map((raw) => Map<String, dynamic>.from(raw))
            .toList();
        await savePendingFlexibleRequestsToStorage();
        if (!_disposed) {
          notifyListeners();
        }
      }
    } catch (e) {
      print('❌ [TutorHomeProvider] Error sincronizando tutor-requests: $e');
    }
  }

  // 1. CARGA INICIAL (Ahora carga la foto, Google Calendar y solicitudes reales desde BD)
  Future<void> loadHomeData(BuildContext context) async {
    isLoading = true;
    notifyListeners();

    // Sincroniza la foto local rápido antes de pedir a internet
    syncProfileImageFromAuthProvider(context);

    // Carga rápida desde caché local mientras llega la respuesta real de BD
    await loadPendingFlexibleRequestsFromStorage();

    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    // Ejecuta las consultas de la API al mismo tiempo
    await Future.wait([
      loadTutoringAvailability(context),
      fetchNextBooking(context),
      loadProfileImage(context),
      syncPendingFlexibleRequestsFromApi(context),
      authProvider.refreshCalendarStatus(),
    ]);

    if (_disposed) return;
    isLoading = false;
    notifyListeners();
  }

  String cleanImageUrl(String url) {
    if (url.contains('https://classgoapp.com/storagehttps://classgoapp.com')) {
      return url.replaceFirst(
          'https://classgoapp.com/storagehttps://classgoapp.com',
          'https://classgoapp.com');
    }
    if (url.contains('/storage/storage/')) {
      return url.replaceFirst('/storage/storage/', '/storage/');
    }
    return url;
  }

  void syncProfileImageFromAuthProvider(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final authImageUrl = authProvider.userData?['user']?['profile']?['image'] ??
        authProvider.userData?['user']?['profile']?['profile_image'];

    if (authImageUrl != null &&
        authImageUrl.isNotEmpty &&
        authImageUrl != profileImageUrl) {
      profileImageUrl = cleanImageUrl(authImageUrl);
      notifyListeners();
    }
  }

  Future<void> loadProfileImage(BuildContext context) async {
    isLoadingProfileImage = true;
    notifyListeners();

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;
      final userId = authProvider.userId;

      // Primero verificar si ya tenemos una imagen en el AuthProvider
      final cachedImageUrl = authProvider.userData?['user']?['profile']
              ?['image'] ??
          authProvider.userData?['user']?['profile']?['profile_image'];

      if (cachedImageUrl != null && cachedImageUrl.isNotEmpty) {
        profileImageUrl = cleanImageUrl(cachedImageUrl);
        notifyListeners();
      }

      if (token != null && userId != null) {
        final response = await getUserProfileImage(token, userId);

        if (response['success'] == true && response['data'] != null) {
          final profileData = response['data'];
          final apiProfileImageUrl = profileData['profile_image'];

          if (apiProfileImageUrl != null && apiProfileImageUrl.isNotEmpty) {
            final cleanUrl = cleanImageUrl(apiProfileImageUrl);
            profileImageUrl = cleanUrl;

            // Actualizar también en el AuthProvider
            authProvider.updateProfileImage(cleanUrl);
            notifyListeners();
          }
        }
      }
    } catch (e) {
      print('Error cargando imagen: $e');
    } finally {
      isLoadingProfileImage = false;
      notifyListeners();
    }
  }

  // LÓGICA DE CITAS Y DISPONIBILIDAD

  Future<void> loadTutoringAvailability(BuildContext context) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.token == null || authProvider.userId == null) return;

      final response = await getTutorTutoringAvailability(
          authProvider.token, authProvider.userId!);

      if (response['success'] == true) {
        final rawAvail = response['available_for_tutoring'];
        isAvailable = rawAvail == true || rawAvail == 1 || rawAvail == '1';
        if (!_disposed) {
          notifyListeners();
        }
      }
    } catch (e) {
      print('Error cargando disponibilidad: $e');
    }
  }

  Future<void> fetchNextBooking(BuildContext context) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;
      final userId = authProvider.userId;

      if (token != null && userId != null) {
        final bookings = await getUserBookingsById(token, userId);
        final now = DateTime.now();

        final validBookings = bookings.where((b) {
          final status = (b['status'] ?? '').toString().toLowerCase();
          final start = DateTime.tryParse(b['start_time'] ?? '') ?? now;
          final bookingStatus = BookingStatus.fromString(status);
          final isValidStatus = bookingStatus.isActive || bookingStatus.isPending;
          final isFuture = start.isAfter(now.subtract(const Duration(minutes: 30)));
          return isValidStatus && isFuture;
        }).toList();

        validBookings.sort((a, b) {
          final dateA = DateTime.tryParse(a['start_time'] ?? '') ?? now;
          final dateB = DateTime.tryParse(b['start_time'] ?? '') ?? now;
          return dateA.compareTo(dateB);
        });

        nextBooking = validBookings;
        notifyListeners();
      }
    } catch (e) {
      print('Error obteniendo citas: $e');
    }
  }

  Future<void> refreshOnlySubjects(BuildContext context) async {
    try {
      print('🔄 Refrescando tutorías y perfil...');

      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      await authProvider.refreshProfileFromServer();

      await Future.wait([
        loadProfileImage(context),
        fetchNextBooking(context),
        syncPendingFlexibleRequestsFromApi(context),
        authProvider.refreshCalendarStatus(force: true),
      ]);

      print('✅ Tutorías y perfil actualizados correctamente');
    } catch (e) {
      print('❌ Error en el refresco silencioso: $e');
    }
  }

  Future<void> handleAvailabilityToggle(
      BuildContext context, bool newState) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.token == null || authProvider.userId == null) return;

    // Regla D3: no permitir activar disponibilidad si falta o caducó Google Calendar
    if (newState &&
        (!authProvider.calendarConnected ||
            authProvider.calendarNeedsReconnect)) {
      final refreshedOk = await authProvider.refreshCalendarStatus(force: true);
      if (!refreshedOk || authProvider.calendarNeedsReconnect) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                authProvider.calendarNeedsReconnect
                    ? 'Tu conexión con Google Calendar caducó. Reconéctala en la tarjeta superior para activar tu disponibilidad.'
                    : 'Debes conectar tu Google Calendar antes de activar tu disponibilidad.',
              ),
              backgroundColor: const Color(0xFFD97706),
              duration: const Duration(seconds: 4),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }
    }

    final bool previousState = isAvailable;
    isAvailable = newState;
    notifyListeners();

    if (newState) {
      try {
        final player = AudioPlayer();
        await player.play(AssetSource('sounds/success.mp3'));
      } catch (_) {}
    }

    try {
      final result = await updateTutoringAvailability(
          authProvider.token!, authProvider.userId!, newState);

      if (result['success'] == true) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content:
                Text(newState ? '¡Estás visible!' : 'Modo invisible activado'),
            backgroundColor:
                newState ? AppColors.stateSuccess : AppColors.stateMuted,
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ));
        }
      } else {
        isAvailable = previousState;
        notifyListeners();
        if (result['google_calendar_required'] == true) {
          await authProvider.refreshCalendarStatus(force: true);
        }
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(result['message']?.toString() ??
                'No se pudo actualizar tu disponibilidad.'),
            backgroundColor: const Color(0xFFD97706),
            duration: const Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
          ));
        }
      }
    } catch (e) {
      isAvailable = previousState;
      notifyListeners();
    }
  }

  // Lógica pura de API para cambiar estado
  Future<bool> changeBookingStatusToCursando(
      BuildContext context, int bookingId) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.token == null) throw Exception("No hay token");

      final result =
          await changeBookingToCursando(authProvider.token!, bookingId);

      if (result['success'] == true) {
        // Recargar la lista de citas para actualizar la UI automáticamente
        await fetchNextBooking(context);
        return true;
      } else {
        throw Exception(result['message'] ?? 'Error al cambiar el estado');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Error: $e'),
        backgroundColor: Colors.red,
      ));
      return false;
    }
  }

  // Lógica para abrir Meet
  void openMeetLink(BuildContext context, String meetLink) async {
    try {
      if (meetLink.isEmpty) throw Exception("El enlace está vacío");
      final url = Uri.parse(meetLink);
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Error al abrir Meet: $e'),
        backgroundColor: Colors.red,
      ));
    }
  }
}
