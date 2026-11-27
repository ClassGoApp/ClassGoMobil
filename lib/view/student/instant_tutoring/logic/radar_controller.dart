import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_projects/view/student/instant_tutoring/widgets/tutor_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_projects/api_structure/api_service.dart';
import 'package:flutter_projects/api_structure/config/app_config.dart';
import 'package:flutter_projects/view/student/widgets/active_instant_tutoring_card.dart';

class RadarController extends ChangeNotifier {
  final String subjectId;
  final String subjectName;
  final int initialSeconds;
  final bool isDirect;  // Modo directo vs broadcast
  final int? tutorId;   // ID del tutor específico
  final String? tutorName;
  final String? initialBatchId; // Batch ya creado (ej. desde modal directo o recuperado)

  int currentSeconds = 0;
  bool isSearching = true;
  bool isTimeout = false;
  String? errorMessage;
  List<TutorResponse> acceptedTutors = [];
  String? batchId;
  bool isProcessing = false;
  bool isCancelling = false;

  Timer? _countdownTimer;
  Timer? _pollingTimer;
  int? _targetExpiresMs;

  RadarController({
    required this.subjectId,
    this.subjectName = '',
    this.initialSeconds = 300,
    this.isDirect = false,
    this.tutorId,
    this.tutorName,
    this.initialBatchId,
  }) {
    currentSeconds = initialSeconds.clamp(0, 300);
    batchId = initialBatchId;
    _initSearch();
  }

  int _extractSecondsFromBackend(Map<String, dynamic> data, int fallback) {
    if (data['seconds_left'] != null) {
      final s = int.tryParse(data['seconds_left'].toString());
      if (s != null) return s.clamp(0, 300);
    }
    if (data['expires_at_ms'] != null && data['server_now_ms'] != null) {
      final expMs = int.tryParse(data['expires_at_ms'].toString());
      final nowMs = int.tryParse(data['server_now_ms'].toString());
      if (expMs != null && nowMs != null) {
        return ((expMs - nowMs) / 1000).round().clamp(0, 300);
      }
    }
    if (data['expires_at'] != null) {
      final exp = DateTime.tryParse(data['expires_at'].toString());
      if (exp != null) {
        final diff = exp.difference(DateTime.now()).inSeconds;
        if (diff > 0) return diff.clamp(0, 300);
      }
    }
    return fallback.clamp(0, 300);
  }

  // CREAR BATCH Y BUSCAR
  Future<void> _initSearch() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      if (token.isEmpty) {
        errorMessage = 'Sesión no válida. Inicia sesión nuevamente.';
        notifyListeners();
        return;
      }

      print("🕵️‍♂️ TIEMPO LOCAL INICIAL: $currentSeconds segundos");
      print("📍 Modo: ${isDirect ? 'DIRECTO (tutor_id: $tutorId)' : 'BROADCAST'}");

      if (batchId != null && batchId!.isNotEmpty) {
        // El batch ya fue creado previamente (ej. desde modal de tutor directo o sesión recuperada)
        final cachedExpiresMs = prefs.getInt('active_instant_expires_at_ms') ?? 0;
        final nowMs = DateTime.now().millisecondsSinceEpoch;
        if (cachedExpiresMs > nowMs) {
          _targetExpiresMs = cachedExpiresMs;
          currentSeconds = ((cachedExpiresMs - nowMs) / 1000).ceil().clamp(0, 300);
        }

        try {
          final statusData = await getBatchStatus(int.parse(batchId!), token);
          if (statusData['expires_at_ms'] != null) {
            final expMs = int.tryParse(statusData['expires_at_ms'].toString());
            if (expMs != null && expMs > DateTime.now().millisecondsSinceEpoch) {
              _targetExpiresMs = expMs;
            }
          }
          currentSeconds = _extractSecondsFromBackend(statusData, currentSeconds);
          final status = statusData['status']?.toString().toLowerCase() ?? '';
          if (status == 'expired' || status == 'failed' || status == 'cancelled' || currentSeconds <= 0) {
            _triggerTimeout();
            return;
          }
        } catch (_) {}
        await ActiveInstantTutoringCard.saveActiveBatchLocally(
          batchId: batchId!,
          subjectId: subjectId,
          subjectName: subjectName,
          secondsLeft: currentSeconds,
          isDirect: isDirect,
          tutorId: tutorId,
          tutorName: tutorName,
          expiresAtMs: _targetExpiresMs,
        );
        _startTimers(token);
        await _pollOnce(token);
        notifyListeners();
        return;
      }

      // ✅ Pasar tutorId si es directo
      final data = await startRadarSearch(
        subjectId,
        token,
        tutorId: tutorId,
      );

      batchId = data['batch_id']?.toString() ?? data['id']?.toString();
      print("✅ BATCH CREADO - ID: $batchId");

      final bool isAlreadyActive = data['already_active'] == true;

      if (data['expires_at_ms'] != null) {
        final expMs = int.tryParse(data['expires_at_ms'].toString());
        if (expMs != null && expMs > DateTime.now().millisecondsSinceEpoch) {
          _targetExpiresMs = expMs;
        }
      }

      // Sincronizar con el tiempo real de expiración del backend (5 min = 300s)
      currentSeconds = _extractSecondsFromBackend(data, initialSeconds);

      if (isAlreadyActive && batchId != null) {
        try {
          final statusData = await getBatchStatus(int.parse(batchId!), token);
          if (statusData['expires_at_ms'] != null) {
            final expMs = int.tryParse(statusData['expires_at_ms'].toString());
            if (expMs != null && expMs > DateTime.now().millisecondsSinceEpoch) {
              _targetExpiresMs = expMs;
            }
          }
          currentSeconds = _extractSecondsFromBackend(statusData, currentSeconds);
        } catch (_) {}
      }

      if (batchId != null && batchId!.isNotEmpty && currentSeconds > 0) {
        await ActiveInstantTutoringCard.saveActiveBatchLocally(
          batchId: batchId!,
          subjectId: subjectId,
          subjectName: subjectName,
          secondsLeft: currentSeconds,
          isDirect: isDirect,
          tutorId: tutorId,
          tutorName: tutorName,
          expiresAtMs: _targetExpiresMs,
        );
      }

      // ✅ Solo enviar emails si es broadcast Y no estaba activo
      if (batchId != null && batchId!.isNotEmpty && !isAlreadyActive && !isDirect) {
        sendRadarEmails(int.parse(batchId!), token);
      } else if (isDirect) {
        print("📩 Modo DIRECTO: Solicitud enviada automáticamente al tutor específico por el backend");
      }

      _startTimers(token);
      await _pollOnce(token);
      notifyListeners();
    } catch (e) {
      print("🔥 Error Búsqueda: $e");
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      _countdownTimer?.cancel();
      _pollingTimer?.cancel();
      notifyListeners();
    }
  }

  Future<void> _pollOnce(String token) async {
    if (batchId == null || isTimeout) return;
    try {
      final jsonResponse = await pollAcceptedTutors(batchId!, token);

      final String status =
          jsonResponse['status']?.toString().toLowerCase() ?? '';
      final List<dynamic> candidatosNuevos = jsonResponse['data'] ?? [];

      if (candidatosNuevos.isNotEmpty) {
        isSearching = false;
        acceptedTutors = candidatosNuevos.map<TutorResponse>((json) {
          String img = json['image'] ?? 'assets/images/default_avatar.png';

          if (!img.startsWith('http') && !img.startsWith('assets')) {
            img = '${AppConfig.mediaBaseUrl}/$img';
          }

          return TutorResponse(
            id: json['id'] ?? 0,
            name: "${json['first_name'] ?? 'Tutor'} ${json['last_name'] ?? ''}".trim(),
            avatarUrl: img,
            isVerified: json['is_verified'] == 1 || json['is_verified'] == true,
            pricePerHour: "${json['price'] ?? '0.00'} Bs",
            rating: double.tryParse(json['rating']?.toString() ?? '5.0') ?? 5.0,
          );
        }).toList();

        print("👀 ${candidatosNuevos.length} Tutor(es) listos encontrados!");
        notifyListeners();
        return;
      }

      if (status == 'done' || status == 'failed' || status == 'expired' || status == 'cancelled') {
        print("🛑 El backend cerró el radar con estado: $status");
        _triggerTimeout();
        return;
      }

      // Sincronizar reloj con el backend para respetar estrictamente los 5 minutos del servidor
      try {
        final statusData = await getBatchStatus(int.parse(batchId!), token);
        final backendStatus = statusData['status']?.toString().toLowerCase() ?? '';
        if (backendStatus == 'expired' || backendStatus == 'failed' || backendStatus == 'cancelled') {
          _triggerTimeout();
          return;
        }
        if (statusData['seconds_left'] != null) {
          final backendSecs = int.tryParse(statusData['seconds_left'].toString());
          if (backendSecs != null) {
            if (backendSecs <= 0) {
              _triggerTimeout();
              return;
            }
            // Si hay desfase mayor a 2 segundos (ej. app en background), sincronizar con el backend
            if ((currentSeconds - backendSecs).abs() > 2) {
              currentSeconds = backendSecs.clamp(0, 300);
              notifyListeners();
            }
          }
        }
      } catch (_) {}
    } catch (e) {
      print("Error silencioso en polling: $e");
    }
  }

  // INICIAR RELOJ Y POLLING
  void _startTimers(String token) {
    _countdownTimer?.cancel();
    _pollingTimer?.cancel();

    final now = DateTime.now().millisecondsSinceEpoch;
    _targetExpiresMs ??= now + (currentSeconds * 1000);

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final currentNow = DateTime.now().millisecondsSinceEpoch;
      final calculated = ((_targetExpiresMs! - currentNow) / 1000).ceil();
      if (calculated > 0) {
        if (currentSeconds != calculated) {
          currentSeconds = calculated.clamp(0, 300);
          notifyListeners();
        }
      } else {
        _triggerTimeout();
      }
    });

    // Preguntar al backend si alguien aceptó (Cada 3s)
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (timer) async {
      await _pollOnce(token);
    });
  }

  void _triggerTimeout() {
    _countdownTimer?.cancel();
    _pollingTimer?.cancel();
    currentSeconds = 0;
    isTimeout = true;
    ActiveInstantTutoringCard.clearActiveBatchLocally();
    notifyListeners();
  }

  // DESCARTAR TUTOR
  void removeTutor(int index) {
    acceptedTutors.removeAt(index);
    if (acceptedTutors.isEmpty) {
      isSearching = true;
    }
    notifyListeners();
  }

  // CANCELAR BÚSQUEDA
  Future<bool> cancelBatch() async {
    if (batchId == null || isCancelling) return false;

    isCancelling = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      if (token.isEmpty) return false;

      await cancelRadarSearch(int.parse(batchId!), token);
      await ActiveInstantTutoringCard.clearActiveBatchLocally();
      return true;
    } catch (e) {
      print("Error al cancelar batch: $e");
      await ActiveInstantTutoringCard.clearActiveBatchLocally();
      return true;
    } finally {
      _countdownTimer?.cancel();
      _pollingTimer?.cancel();
      isCancelling = false;
      notifyListeners();
    }
  }

  // 5. CONFIRMAR (Ir a pago)
  Future<Map<String, dynamic>> confirmTutor(int itemId) async {
    isProcessing = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      final res = await reserveTutor(int.parse(batchId!), itemId, token);
      if (res['success'] == true) {
        final bookingId = res['booking_id'] is int
            ? res['booking_id'] as int
            : int.tryParse(res['booking_id']?.toString() ?? '') ?? 0;

        final selectedTutor = acceptedTutors.firstWhere(
          (t) => t.id == itemId,
          orElse: () => TutorResponse(
            id: itemId,
            name: tutorName ?? 'Tutor',
            avatarUrl: '',
            pricePerHour: '${res['precio'] ?? '0.00'} Bs',
          ),
        );

        if (bookingId > 0 && batchId != null) {
          await ActiveInstantTutoringCard.saveActivePaymentLocally(
            batchId: batchId!,
            bookingId: bookingId,
            subjectId: subjectId,
            subjectName: subjectName,
            secondsLeft: 300,
            tutor: selectedTutor,
          );
        }
      }
      return res;
    } finally {
      isProcessing = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _pollingTimer?.cancel();
    super.dispose();
  }
}
