import 'dart:async';
import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_projects/api_structure/config/firebase_options.dart';
import 'package:flutter_projects/main.dart';
import 'package:flutter_projects/provider/auth_provider.dart';
import 'package:flutter_projects/view/student/dashboard_student.dart';
import 'package:flutter_projects/view/tutor/features/Instant_tutoring/accept_tutoring_screen.dart';
import 'package:flutter_projects/view/tutor/features/Instant_tutoring/confirmation_tutoring_screen.dart';
import 'package:flutter_projects/view/tutor/features/Instant_tutoring/ready_tutoring_screen.dart';
import 'package:flutter_projects/view/tutor/features/Instant_tutoring/view_wait_tutoring_screen.dart';
import 'package:flutter_projects/view/tutor/features/agenda/schedule_request_detail_screen.dart';
import 'package:flutter_projects/view/tutor/features/home/providers/tutor_home_provider.dart';
import 'package:overlay_support/overlay_support.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Handler oficial de FlutterFire para mensajes recibidos con la app en segundo plano o cerrada.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (_) {}

  debugPrint(
      '🔔 [FCM Background] Notificación recibida en segundo plano/cerrada: ${message.data}');

  final data = message.data;
  final screen = data['screen'];
  final type = data['type'];

  if (screen == 'solicitud_detalle' ||
      screen == 'detalle_solicitud' ||
      type == 'solicitud_tutor_personalizada' ||
      type == 'solicitud_flexible') {
    await NotificationTopicService.cacheFlexibleRequestPayload(data);
  }
}

class NotificationTopicService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static const String _tutorTopic = 'tutor';
  static const String _tutorLegacyTopic = 'tutores';
  static const String _studentTopic = 'estudiantes';
  static const String _fcmRoleKey = 'fcm_user_role';
  static const String _flexibleStorageKey = 'cached_pending_flexible_requests';
  static const MethodChannel _notificationClickChannel =
      MethodChannel('classgo/notification_click');

  static bool _nativeClickBridgeInitialized = false;
  static bool _listenersInitialized = false;
  static bool _isHomeReady = false;
  static Map<String, dynamic>? _pendingNavigationData;

  static StreamSubscription<RemoteMessage>? _onMessageSub;
  static StreamSubscription<RemoteMessage>? _onMessageOpenedAppSub;

  static const Set<String> _navigableTargets = {
    'solicitud_tutor',
    'solicitud_detalle',
    'detalle_solicitud',
    'tutor_aceptado',
    'tutor_rechazado',
    'tutoria_lista',
    'booking_detail',
    'tutor_detail',
  };

  /// Indica si un `target` FCM realmente navega a una pantalla de acción en la app
  /// (evita mostrar un botón "Ver" sin acción en notificaciones informativas como `feed`).
  static bool hasNavigableTarget(String target) {
    return _navigableTargets.contains(target.trim());
  }

  /// Extrae y normaliza destino, token y enlace desde cualquier payload FCM de ClassGo.
  /// Función pura testeable con `flutter test`.
  static Map<String, dynamic> normalizePushRoute(Map<String, dynamic> rawData) {
    final screen = rawData['screen']?.toString().trim() ?? '';
    final type = rawData['type']?.toString().trim() ?? '';

    Map<String, dynamic>? decodedTutor;
    var rawTutor = rawData['data_tutor'];
    if (rawTutor is String && rawTutor.trim().isNotEmpty) {
      try {
        var parsed = jsonDecode(rawTutor);
        if (parsed is String) {
          parsed = jsonDecode(parsed);
        }
        if (parsed is Map) {
          decodedTutor = Map<String, dynamic>.from(parsed);
        }
      } catch (_) {}
    } else if (rawTutor is Map) {
      decodedTutor = Map<String, dynamic>.from(rawTutor);
    }

    final token = decodedTutor?['token']?.toString() ??
        decodedTutor?['accept_token']?.toString() ??
        rawData['token']?.toString() ??
        rawData['accept_token']?.toString();

    final meetLink = decodedTutor?['meet_link']?.toString() ??
        decodedTutor?['meeting_link']?.toString() ??
        rawData['meeting_link']?.toString() ??
        '';

    final bookingId = rawData['booking_id']?.toString() ??
        decodedTutor?['booking_id']?.toString();

    String target = screen;
    if (target.isEmpty) {
      if (type == 'solicitud_tutor_personalizada' ||
          type == 'solicitud_flexible') {
        target = 'solicitud_detalle';
      } else if (type == 'tutoria_instant') {
        target = 'solicitud_tutor';
      } else if (type == 'tutoria_elegida') {
        target = 'tutor_aceptado';
      } else if (type == 'tutoria_no_elegida') {
        target = 'tutor_rechazado';
      } else if (type == 'estudiante_unido_meet') {
        target = 'tutoria_lista';
      } else if (type.startsWith('booking_')) {
        target = 'booking_detail';
      } else if (type == 'tutor_verified') {
        target = 'tutor_detail';
      }
    }

    return {
      'target': target,
      'type': type,
      'token': token,
      'meet_link': meetLink,
      'booking_id': bookingId,
      'data_tutor': decodedTutor,
    };
  }

  /// Guarda una solicitud flexible en caché local deduplicando por token.
  static Future<void> cacheFlexibleRequestPayload(
      Map<String, dynamic> data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      final jsonStr = prefs.getString(_flexibleStorageKey);
      List<dynamic> list = [];
      if (jsonStr != null && jsonStr.isNotEmpty) {
        try {
          list = jsonDecode(jsonStr);
        } catch (_) {}
      }

      final normalized = normalizePushRoute(data);
      final String? newToken = normalized['token']?.toString();

      if (newToken != null && newToken.isNotEmpty) {
        list.removeWhere((item) {
          if (item is Map) {
            final itemNorm =
                normalizePushRoute(Map<String, dynamic>.from(item));
            return itemNorm['token']?.toString() == newToken;
          }
          return false;
        });
      }

      list.insert(0, data);
      await prefs.setString(_flexibleStorageKey, jsonEncode(list));
    } catch (e) {
      debugPrint('❌ [FCM] Error al cachear solicitud flexible: $e');
    }
  }

  static Future<void> _persistCurrentRole(String role) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_fcmRoleKey, role);
  }

  /// Inicializa listeners globales de FCM UNA sola vez al arrancar la app
  /// (evita listeners duplicados y captura `getInitialMessage()` para post-Splash).
  static Future<void> initializeBaseListeners() async {
    await _setupNativeNotificationClickBridge();

    if (_listenersInitialized) {
      return;
    }
    _listenersInitialized = true;

    try {
      await _messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
    } catch (_) {}

    _onMessageSub?.cancel();
    _onMessageSub = FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint(
          '🔔 [FCM Foreground] title=${message.notification?.title} data=${message.data}');
      _handleForegroundMessage(message);
    });

    _onMessageOpenedAppSub?.cancel();
    _onMessageOpenedAppSub =
        FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint('🔔 [FCM OpenedApp] data=${message.data}');
      _handleNavigation(message, navigatorKey);
    });

    try {
      final initialMessage = await _messaging.getInitialMessage();
      if (initialMessage != null) {
        debugPrint(
            '🔔 [FCM InitialMessage - App estaba cerrada] data=${initialMessage.data}');
        _enqueueOrNavigate(Map<String, dynamic>.from(initialMessage.data));
      }
    } catch (e) {
      debugPrint('⚠️ [FCM] Error leyendo getInitialMessage: $e');
    }
  }

  /// Llamado por `SplashTransicion` justo después de montar `RoleBasedNavigation`
  /// para que el Splash jamás pise la pantalla abierta desde una notificación.
  static void markHomeReadyAndConsume(GlobalKey<NavigatorState> navKey) {
    _isHomeReady = true;
    final pending = _pendingNavigationData;
    if (pending != null) {
      _pendingNavigationData = null;
      Future.delayed(const Duration(milliseconds: 350), () {
        _handleNavigationFromData(pending, navKey);
      });
    }
  }

  static void _enqueueOrNavigate(Map<String, dynamic> data) {
    if (data.isEmpty) return;
    if (!_isHomeReady || navigatorKey.currentContext == null) {
      _pendingNavigationData = Map<String, dynamic>.from(data);
      debugPrint('📌 [FCM] Navegación encolada hasta terminar Splash: $data');
      return;
    }
    _handleNavigationFromData(data, navigatorKey);
  }

  static void _handleForegroundMessage(RemoteMessage message) {
    final data = Map<String, dynamic>.from(message.data);
    final route = normalizePushRoute(data);
    final target = route['target']?.toString() ?? '';
    final type = route['type']?.toString() ?? '';
    final context = navigatorKey.currentContext;
    bool autoNavigated = false;

    if (target == 'solicitud_tutor') {
      if (context != null) {
        try {
          final homeProvider =
              Provider.of<TutorHomeProvider>(context, listen: false);
          homeProvider.setPendingTutoringRequest(data);
          homeProvider.startTutoringTimer();
        } catch (e) {
          debugPrint('Error actualizando TutorHomeProvider (solicitud_tutor): $e');
        }
      }
    } else if (target == 'solicitud_detalle' ||
        target == 'detalle_solicitud') {
      cacheFlexibleRequestPayload(data);
      if (context != null) {
        try {
          final homeProvider =
              Provider.of<TutorHomeProvider>(context, listen: false);
          homeProvider.setPendingFlexibleRequest(data);
        } catch (_) {}
      }
      DashboardStudent.goToHomeAndRefresh();
    } else if (target == 'tutor_aceptado') {
      if (context != null) {
        try {
          final homeProvider =
              Provider.of<TutorHomeProvider>(context, listen: false);
          homeProvider.resetTutoringTimer();
          homeProvider.setRequestRejected(false);
          homeProvider.setRequestChosen(true);
          autoNavigated = true;
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const VistaFuisteElegido()),
          );
        } catch (e) {
          debugPrint('Error procesando tutor_aceptado en primer plano: $e');
        }
      }
    } else if (target == 'tutor_rechazado') {
      if (context != null) {
        try {
          final homeProvider =
              Provider.of<TutorHomeProvider>(context, listen: false);
          homeProvider.setRequestRejected(true);
        } catch (e) {
          debugPrint('Error actualizando tutor_rechazado: $e');
        }
      }
    } else if (target == 'tutoria_lista') {
      if (context != null) {
        try {
          final homeProvider =
              Provider.of<TutorHomeProvider>(context, listen: false);
          final link = route['meet_link']?.toString() ?? '';
          homeProvider.setTutoringReady(link);
          autoNavigated = true;
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
                builder: (_) => VistaTutoriaLista(meetLink: link)),
            (route) => route.isFirst,
          );
        } catch (e) {
          debugPrint('Error procesando tutoria_lista: $e');
        }
      }
    } else if (target == 'booking_detail') {
      DashboardStudent.goToHomeAndRefresh();
      if (context != null) {
        try {
          Provider.of<TutorHomeProvider>(context, listen: false)
              .fetchNextBooking(context);
        } catch (_) {}
      }
    } else if (type == 'identity_verification_approved') {
      if (context != null) {
        try {
          final authProvider =
              Provider.of<AuthProvider>(context, listen: false);
          authProvider.setIdentityStatus('accepted');
          authProvider.refreshProfile();
          Provider.of<TutorHomeProvider>(context, listen: false)
              .showVerifiedBannerBriefly();
        } catch (e) {
          debugPrint('Error procesando identity_verification_approved: $e');
        }
      }
    } else if (type == 'identity_verification_rejected') {
      if (context != null) {
        try {
          final authProvider =
              Provider.of<AuthProvider>(context, listen: false);
          authProvider.setIdentityStatus('rejected');
          authProvider.refreshProfile();
        } catch (e) {
          debugPrint('Error procesando identity_verification_rejected: $e');
        }
      }
    }

    // Mostrar banner flotante con identidad ClassGo si hay título/cuerpo y no se autonavegó
    final title = message.notification?.title ?? data['title']?.toString();
    final body = message.notification?.body ?? data['body']?.toString();
    if (!autoNavigated && (title != null || body != null)) {
      final canNavigate = hasNavigableTarget(target);
      try {
        showOverlayNotification(
          (overlayContext) {
            return SlideDismissible(
              key: ValueKey(
                'fcm_banner_${message.messageId ?? DateTime.now().microsecondsSinceEpoch}',
              ),
              direction: DismissDirection.up,
              child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: canNavigate
                        ? () {
                            OverlaySupportEntry.of(overlayContext)?.dismiss();
                            _handleNavigationFromData(data, navigatorKey);
                          }
                        : () =>
                            OverlaySupportEntry.of(overlayContext)?.dismiss(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF023047), Color(0xFF0B415F)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: const Color(0xFF219EBC).withValues(alpha: 0.45),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF023047).withValues(alpha: 0.32),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.12),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Image.asset(
                              'assets/images/logo_classgo.png',
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.notifications_active_rounded,
                                color: Color(0xFF023047),
                                size: 22,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Text(
                                      'ClassGo',
                                      style: TextStyle(
                                        fontFamily: 'Manrope',
                                        color: Color(0xFF8ECAE6),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      width: 4,
                                      height: 4,
                                      decoration: const BoxDecoration(
                                        color: Color(0xFFFB8500),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Ahora',
                                      style: TextStyle(
                                        fontFamily: 'Manrope',
                                        color:
                                            Colors.white.withValues(alpha: 0.65),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  title ?? 'Nueva notificación',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'Manrope',
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    height: 1.25,
                                  ),
                                ),
                                if (body != null && body.trim().isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    body,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: 'Manrope',
                                      color:
                                          Colors.white.withValues(alpha: 0.85),
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w400,
                                      height: 1.3,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (canNavigate)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF219EBC),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Text(
                                'Ver',
                                style: TextStyle(
                                  fontFamily: 'Manrope',
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            )
                          else
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 28,
                                minHeight: 28,
                              ),
                              icon: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: Colors.white.withValues(alpha: 0.7),
                              ),
                              onPressed: () =>
                                  OverlaySupportEntry.of(overlayContext)
                                      ?.dismiss(),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            );
          },
          duration: const Duration(seconds: 5),
        );
      } catch (e) {
        debugPrint('No se pudo mostrar banner foreground: $e');
      }
    }
  }

  /// Suscribe al usuario según su rol sin duplicar listeners globales.
  static Future<void> configureTopics(String rol) async {
    try {
      await initializeBaseListeners();

      final normalizedRole = rol.trim().toLowerCase();

      await Future.wait([
        _messaging.unsubscribeFromTopic(_tutorTopic),
        _messaging.unsubscribeFromTopic(_tutorLegacyTopic),
        _messaging.unsubscribeFromTopic(_studentTopic),
      ]).timeout(const Duration(seconds: 3), onTimeout: () {
        debugPrint('Timeout al desuscribirse de topics antiguos.');
        return [];
      });

      if (normalizedRole == 'tutor') {
        await Future.wait([
          _messaging.subscribeToTopic(_tutorTopic),
          _messaging.subscribeToTopic(_tutorLegacyTopic),
        ]).timeout(const Duration(seconds: 3), onTimeout: () {
          debugPrint('Timeout al suscribirse a topics de tutor.');
          return [];
        });
        await _persistCurrentRole('tutor');
        debugPrint(
            'Suscrito a topics: $_tutorTopic, $_tutorLegacyTopic (rol tutor)');
      } else if (normalizedRole == 'student' ||
          normalizedRole == 'estudiante') {
        await _messaging
            .subscribeToTopic(_studentTopic)
            .timeout(const Duration(seconds: 3), onTimeout: () {
          debugPrint('Timeout al suscribirse a topic de estudiante.');
        });
        await _persistCurrentRole('student');
        debugPrint('Suscrito a topic: $_studentTopic (rol student)');
      } else {
        await _persistCurrentRole('unknown');
      }
    } catch (e) {
      debugPrint('Error al configurar topics: $e');
    }
  }

  /// Desuscribir de todos (por ejemplo al hacer logout)
  static Future<void> unsubscribeAll() async {
    try {
      await Future.wait([
        _messaging.unsubscribeFromTopic(_tutorTopic),
        _messaging.unsubscribeFromTopic(_tutorLegacyTopic),
        _messaging.unsubscribeFromTopic(_studentTopic),
      ]).timeout(const Duration(seconds: 2), onTimeout: () => []);

      await _persistCurrentRole('none');
      debugPrint('Desuscrito de todos los topics');
    } catch (e) {
      debugPrint('Error al desuscribirse: $e');
    }
  }

  static Future<void> subscribe(String topic) async {
    try {
      await _messaging.subscribeToTopic(topic);
    } catch (e) {
      debugPrint('Error al suscribirse a $topic: $e');
    }
  }

  static Future<void> unsubscribe(String topic) async {
    try {
      await _messaging.unsubscribeFromTopic(topic);
    } catch (e) {
      debugPrint('Error al desuscribirse de $topic: $e');
    }
  }

  static Future<void> subscribeToMassNotification() async {
    try {
      await _messaging
          .subscribeToTopic('mass_notification')
          .timeout(const Duration(seconds: 3), onTimeout: () {
        debugPrint('Timeout al suscribirse a mass_notification.');
      });
    } catch (e) {
      debugPrint('Error al suscribirse a mass_notification: $e');
    }
  }

  /// Solicita permiso de notificaciones en Android 13+ / iOS de forma inteligente:
  /// consulta el estado real del sistema y vuelve a pedir si aún está en `notDetermined`.
  static Future<AuthorizationStatus> requestPermissionOnFirstLaunch() async {
    try {
      final current = await _messaging.getNotificationSettings();
      if (current.authorizationStatus == AuthorizationStatus.authorized ||
          current.authorizationStatus == AuthorizationStatus.provisional) {
        debugPrint(
            '✅ Permiso de notificaciones activo: ${current.authorizationStatus}');
        return current.authorizationStatus;
      }

      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      debugPrint(
          '🔔 Estado permiso notificaciones FCM: ${settings.authorizationStatus}');
      return settings.authorizationStatus;
    } catch (e) {
      debugPrint('⚠️ Error solicitando permiso de notificaciones: $e');
      return AuthorizationStatus.denied;
    }
  }

  static void _handleNavigation(
    RemoteMessage message,
    GlobalKey<NavigatorState> navKey,
  ) {
    final data = Map<String, dynamic>.from(message.data);
    debugPrint('🔔 FCM _handleNavigation recibido. Data: $data');

    final route = normalizePushRoute(data);
    if (route['target'] == 'solicitud_detalle' ||
        route['target'] == 'detalle_solicitud') {
      cacheFlexibleRequestPayload(data);
      final context = navKey.currentContext;
      if (context != null) {
        try {
          Provider.of<TutorHomeProvider>(context, listen: false)
              .addPendingFlexibleRequest(data);
        } catch (_) {}
      }
    }

    _enqueueOrNavigate(data);
  }

  static Future<void> _setupNativeNotificationClickBridge() async {
    if (_nativeClickBridgeInitialized) {
      return;
    }

    _nativeClickBridgeInitialized = true;

    _notificationClickChannel.setMethodCallHandler((MethodCall call) async {
      if (call.method != 'onNotificationClick') {
        return;
      }

      final payload = Map<String, dynamic>.from(call.arguments as Map);
      _enqueueOrNavigate(payload);
    });

    try {
      final initialPayload = await _notificationClickChannel
          .invokeMapMethod<String, dynamic>('getInitialNotificationData');
      if (initialPayload != null && initialPayload.isNotEmpty) {
        _enqueueOrNavigate(initialPayload);
      }
    } catch (e) {
      debugPrint('No se pudo leer payload inicial de notificacion nativa: $e');
    }
  }

  static void _handleNavigationFromData(
    Map<String, dynamic> data,
    GlobalKey<NavigatorState> navKey,
  ) {
    final context = navKey.currentContext;
    if (context == null) {
      _pendingNavigationData = Map<String, dynamic>.from(data);
      return;
    }

    final route = normalizePushRoute(data);
    final target = route['target']?.toString() ?? '';

    switch (target) {
      case 'solicitud_tutor':
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => AcceptTutoringScreen(
              data_tutor: data['data_tutor'],
              onEnterWaitingRoom: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const VistaConfirmacion()),
                );
              },
            ),
          ),
        );
        break;

      case 'tutor_rechazado':
        debugPrint('Notificación de tutor rechazado (ya tomada)');
        break;

      case 'tutor_aceptado':
        try {
          final homeProvider =
              Provider.of<TutorHomeProvider>(context, listen: false);
          homeProvider.setRequestChosen(true);
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const VistaFuisteElegido()),
          );
        } catch (e) {
          debugPrint('Error en navegación tutor_aceptado: $e');
        }
        break;

      case 'solicitud_detalle':
      case 'detalle_solicitud':
        try {
          try {
            Provider.of<TutorHomeProvider>(context, listen: false)
                .setPendingFlexibleRequest(data);
          } catch (_) {}

          final String? tutorToken = route['token']?.toString();
          if (tutorToken != null && tutorToken.isNotEmpty) {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ScheduleRequestDetailScreen(token: tutorToken),
              ),
            );
          } else {
            debugPrint('Error: Token de solicitud no disponible en notificación');
          }
        } catch (e) {
          debugPrint('Error en navegación de solicitud_detalle: $e');
        }
        break;

      case 'tutoria_lista':
        try {
          final homeProvider =
              Provider.of<TutorHomeProvider>(context, listen: false);
          final link = route['meet_link']?.toString() ?? '';
          homeProvider.setTutoringReady(link);
          Navigator.of(context).push(
            MaterialPageRoute(
                builder: (_) => VistaTutoriaLista(meetLink: link)),
          );
        } catch (e) {
          debugPrint('Error en navegación tutoria_lista: $e');
        }
        break;

      case 'booking_detail':
        // Refrescar panel de tutorías del rol activo y volver a la raíz del dashboard
        DashboardStudent.goToHomeAndRefresh();
        try {
          Provider.of<TutorHomeProvider>(context, listen: false)
              .fetchNextBooking(context);
        } catch (_) {}
        Navigator.of(context).popUntil((r) => r.isFirst);
        break;

      case 'tutor_detail':
        DashboardStudent.goToHomeAndRefresh();
        Navigator.of(context).popUntil((r) => r.isFirst);
        break;

      default:
        final type = route['type']?.toString() ?? '';
        if (type == 'identity_verification_approved') {
          try {
            final authProvider =
                Provider.of<AuthProvider>(context, listen: false);
            authProvider.setIdentityStatus('accepted');
            authProvider.refreshProfile();
          } catch (_) {}
        } else if (type == 'identity_verification_rejected') {
          try {
            final authProvider =
                Provider.of<AuthProvider>(context, listen: false);
            authProvider.setIdentityStatus('rejected');
            authProvider.refreshProfile();
          } catch (_) {}
        } else {
          debugPrint('Push sin pantalla específica manejada: $target ($type)');
        }
        break;
    }
  }
}
