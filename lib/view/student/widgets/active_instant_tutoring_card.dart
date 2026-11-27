import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_projects/api_structure/api_service.dart';
import 'package:flutter_projects/provider/auth_provider.dart';
import 'package:flutter_projects/view/student/dashboard_student.dart';
import 'package:flutter_projects/view/student/instant_tutoring/widgets/radar_search_screen.dart';
import 'package:flutter_projects/view/student/instant_tutoring/widgets/student_payment_screen.dart';
import 'package:flutter_projects/view/student/instant_tutoring/widgets/tutor_model.dart';
import 'package:flutter_projects/view/student/reservations/services/reservations_service.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class ActiveInstantTutoringCard extends StatefulWidget {
  const ActiveInstantTutoringCard({super.key});

  /// Notificador global para que cualquier pantalla avise al instante
  /// cuando se crea, cancela o finaliza una tutoría instantánea.
  static final ValueNotifier<int> refreshNotifier = ValueNotifier<int>(0);

  static void notifyRefresh() {
    refreshNotifier.value++;
  }

  static Future<void> saveActivePaymentLocally({
    required String batchId,
    required int bookingId,
    required String subjectName,
    required String subjectId,
    required int secondsLeft,
    required TutorResponse tutor,
    int? expiresAtMs,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final int nowMs = DateTime.now().millisecondsSinceEpoch;
    final int existingExpiresMs =
        prefs.getInt('active_payment_expires_at_ms') ?? 0;
    final int existingBookingId =
        prefs.getInt('active_payment_booking_id') ?? 0;

    int finalExpiresAtMs;
    if (expiresAtMs != null && expiresAtMs > nowMs) {
      finalExpiresAtMs = expiresAtMs;
    } else if (existingBookingId == bookingId && existingExpiresMs > nowMs) {
      // ✅ Preservar el cronómetro existente si ya está en curso y es para el mismo booking
      finalExpiresAtMs = existingExpiresMs;
    } else {
      finalExpiresAtMs =
          nowMs + (secondsLeft.clamp(1, 300) * 1000);
    }

    await prefs.setString('active_payment_batch_id', batchId);
    await prefs.setInt('active_payment_booking_id', bookingId);
    await prefs.setString('active_payment_subject_name', subjectName);
    await prefs.setString('active_payment_subject_id', subjectId);
    await prefs.setInt('active_payment_expires_at_ms', finalExpiresAtMs);
    await prefs.setInt('active_payment_tutor_id', tutor.id);
    await prefs.setString('active_payment_tutor_name', tutor.name);
    await prefs.setString('active_payment_tutor_price', tutor.pricePerHour);
    await prefs.setString('active_payment_tutor_avatar', tutor.avatarUrl);
    notifyRefresh();
  }

  static Future<void> saveActiveBatchLocally({
    required String batchId,
    required String subjectId,
    required String subjectName,
    required int secondsLeft,
    bool isDirect = false,
    int? tutorId,
    String? tutorName,
    int? expiresAtMs,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final int nowMs = DateTime.now().millisecondsSinceEpoch;
    final int existingExpiresMs =
        prefs.getInt('active_instant_expires_at_ms') ?? 0;
    final String existingBatchId =
        prefs.getString('active_instant_batch_id') ?? '';

    int finalExpiresAtMs;
    if (expiresAtMs != null && expiresAtMs > nowMs) {
      finalExpiresAtMs = expiresAtMs;
    } else if (existingBatchId == batchId && existingExpiresMs > nowMs) {
      // ✅ Preservar el cronómetro existente si ya está corriendo para este batch
      finalExpiresAtMs = existingExpiresMs;
    } else {
      finalExpiresAtMs =
          nowMs + (secondsLeft.clamp(1, 300) * 1000);
    }

    await prefs.setString('active_instant_batch_id', batchId);
    await prefs.setString('active_instant_subject_id', subjectId);
    await prefs.setString('active_instant_subject_name', subjectName);
    await prefs.setInt('active_instant_expires_at_ms', finalExpiresAtMs);
    await prefs.setBool('active_instant_is_direct', isDirect);

    if (isDirect) {
      await prefs.setString('active_direct_batch_id', batchId);
      if (tutorId != null) {
        await prefs.setInt('active_direct_tutor_id', tutorId);
      }
      if (tutorName != null && tutorName.trim().isNotEmpty) {
        await prefs.setString('active_direct_tutor_name', tutorName.trim());
      }
      if (subjectName.trim().isNotEmpty) {
        await prefs.setString('active_direct_subject_name', subjectName.trim());
      }
    }
    notifyRefresh();
  }

  static Future<void> clearActiveBatchLocally() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('active_instant_batch_id');
    await prefs.remove('active_instant_subject_id');
    await prefs.remove('active_instant_subject_name');
    await prefs.remove('active_instant_expires_at_ms');
    await prefs.remove('active_instant_is_direct');
    await prefs.remove('active_direct_batch_id');
    await prefs.remove('active_direct_tutor_id');
    await prefs.remove('active_direct_tutor_name');
    await prefs.remove('active_direct_subject_name');
    await prefs.remove('active_payment_batch_id');
    await prefs.remove('active_payment_booking_id');
    await prefs.remove('active_payment_subject_name');
    await prefs.remove('active_payment_subject_id');
    await prefs.remove('active_payment_expires_at_ms');
    await prefs.remove('active_payment_tutor_id');
    await prefs.remove('active_payment_tutor_name');
    await prefs.remove('active_payment_tutor_price');
    await prefs.remove('active_payment_tutor_avatar');
    notifyRefresh();
  }

  /// Verifica si el estudiante ya tiene una tutoría activa/en curso o que choque
  /// con los próximos 25 minutos (ej. bloque 15:01-15:21 siendo las 15:10).
  /// Si existe conflicto, muestra un modal informativo con botón para ir a
  /// Reservas Recientes y devuelve `true`.
  static Future<bool> checkAndShowActiveSessionModal(
    BuildContext context,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      String token = prefs.getString('token') ?? '';
      int? userId = prefs.getInt('user_id');

      if (context.mounted) {
        try {
          final auth = Provider.of<AuthProvider>(context, listen: false);
          if (token.isEmpty && auth.token != null) {
            token = auth.token!;
          }
          userId ??= auth.userId;
        } catch (_) {}
      }

      if (token.isEmpty || userId == null) return false;

      final reservations =
          await ReservationsService.fetchUserReservations(token, userId);
      final now = DateTime.now();
      final instantWindowEnd = now.add(const Duration(minutes: 25));

      ReservationItem? conflicting;
      for (final res in reservations) {
        final start = res.start;
        if (start == null) continue;
        final end = res.end ?? start.add(const Duration(minutes: 20));

        final st = res.status.trim().toLowerCase();
        if (st.isEmpty ||
            st.contains('cancel') ||
            st.contains('rechaz') ||
            st.contains('reject') ||
            st.contains('expir') ||
            st.contains('no_complet') ||
            st == '0' ||
            st == '3' ||
            st == '4') {
          continue;
        }

        final bool isValidStatus = st == '1' ||
            st == '6' ||
            st.contains('aceptad') ||
            st.contains('activ') ||
            st.contains('cursand') ||
            st == 'accepted' ||
            st == 'active' ||
            (res.meetingLink.trim().isNotEmpty &&
                (st == '2' || st.contains('pendient')));

        if (!isValidStatus) continue;

        // Si el bloque ya está en curso o se cruza con los próximos 25 minutos
        if (start.isBefore(instantWindowEnd) && end.isAfter(now)) {
          conflicting = res;
          break;
        }
      }

      if (conflicting == null || !context.mounted) return false;

      final start = conflicting.start!;
      final end = conflicting.end ?? start.add(const Duration(minutes: 20));
      final bool isRunningNow = !now.isBefore(start) && now.isBefore(end);
      final String timeRange =
          '${DateFormat('HH:mm').format(start)} - ${DateFormat('HH:mm').format(end)}';

      await showDialog<void>(
        context: context,
        builder: (dialogCtx) {
          return Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 26, 24, 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.14),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFB8500).withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.event_busy_rounded,
                      color: Color(0xFFFB8500),
                      size: 36,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isRunningNow
                        ? 'Ya tienes una tutoría en curso'
                        : 'Horario ocupado con otra tutoría',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF023047),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    isRunningNow
                        ? 'No puedes iniciar otra tutoría al instante porque actualmente tienes una sesión activa en este horario:'
                        : 'No puedes iniciar otra tutoría al instante porque chocaría con tu próxima tutoría programada:',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.4,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.menu_book_rounded,
                              size: 16,
                              color: Color(0xFF023047),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                conflicting!.subjectName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF023047),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (conflicting.tutorName.trim().isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(
                                Icons.person_outline_rounded,
                                size: 16,
                                color: Color(0xFF64748B),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Tutor: ${conflicting.tutorName}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF475569),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(
                              Icons.access_time_filled_rounded,
                              size: 16,
                              color: Color(0xFFFB8500),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Horario: $timeRange',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFFEA580C),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(dialogCtx).pop(),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            side: const BorderSide(color: Color(0xFFCBD5E1)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Cerrar',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.of(dialogCtx).pop();
                            DashboardStudent.goToHomeAndRefresh();
                            Navigator.of(context, rootNavigator: true)
                                .popUntil((route) => route.isFirst);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF023047),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.history_edu_rounded, size: 18),
                          label: const Text(
                            'Ver tutoría activa',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  State<ActiveInstantTutoringCard> createState() =>
      _ActiveInstantTutoringCardState();
}

class _ActiveInstantTutoringCardState extends State<ActiveInstantTutoringCard>
    with WidgetsBindingObserver {
  bool _isLoading = true;
  bool _isVisible = true;
  Map<String, dynamic>? _activeData;
  int _remainingSeconds = 0;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ActiveInstantTutoringCard.refreshNotifier.addListener(_onExternalRefresh);
    _checkActiveTutoring();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ActiveInstantTutoringCard.refreshNotifier
        .removeListener(_onExternalRefresh);
    _countdownTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _checkActiveTutoring();
    }
  }

  void _onExternalRefresh() {
    if (!mounted) return;
    _isVisible = true;
    _checkActiveTutoring();
  }

  int? _targetExpiresMs;

  void _startCountdown(int initialSeconds, {int? targetExpiresMs, int maxClamp = 300}) {
    _countdownTimer?.cancel();
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    if (targetExpiresMs != null && targetExpiresMs > nowMs) {
      _targetExpiresMs = targetExpiresMs;
    } else {
      _targetExpiresMs =
          nowMs + (initialSeconds.clamp(1, maxClamp) * 1000);
    }

    _remainingSeconds = ((_targetExpiresMs! - nowMs) / 1000).ceil();
    if (_remainingSeconds <= 0) {
      if (mounted) {
        setState(() {
          _remainingSeconds = 0;
          _activeData = null;
        });
      }
      return;
    }

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final currentNow = DateTime.now().millisecondsSinceEpoch;
      final calculatedRemaining =
          ((_targetExpiresMs! - currentNow) / 1000).ceil();

      if (calculatedRemaining <= 0) {
        timer.cancel();
        setState(() {
          _remainingSeconds = 0;
          _activeData = null;
        });
        ActiveInstantTutoringCard.clearActiveBatchLocally();
      } else {
        if (_remainingSeconds != calculatedRemaining) {
          setState(() {
            _remainingSeconds = calculatedRemaining;
          });
        }
      }
    });
  }

  String _formatCountdown(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _checkActiveTutoring() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      final token = prefs.getString('token') ?? '';

      if (token.isEmpty) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      // 1) Mostrar inmediatamente desde caché local (0 ms de espera al volver atrás)
      final int cachedPaymentBookingId =
          prefs.getInt('active_payment_booking_id') ?? 0;
      final int cachedPaymentExpiresMs =
          prefs.getInt('active_payment_expires_at_ms') ?? 0;
      final int nowMs = DateTime.now().millisecondsSinceEpoch;
      final int paymentRemainingSecs =
          ((cachedPaymentExpiresMs - nowMs) / 1000).round();

      if (cachedPaymentBookingId > 0 && paymentRemainingSecs > 0 && mounted) {
        final cachedBatchId =
            prefs.getString('active_payment_batch_id') ?? '';
        final cachedSubjectName =
            prefs.getString('active_payment_subject_name') ??
                'Tutoría al instante';
        final cachedTutorId = prefs.getInt('active_payment_tutor_id') ?? 0;
        final cachedTutorName =
            prefs.getString('active_payment_tutor_name') ?? 'Tutor';
        final cachedTutorPrice =
            prefs.getString('active_payment_tutor_price') ?? '';
        final cachedTutorAvatar =
            prefs.getString('active_payment_tutor_avatar') ?? '';

        setState(() {
          _isVisible = true;
          _isLoading = false;
          _activeData = {
            'type': 'payment_pending',
            'data': {
              'batch_id': cachedBatchId,
              'booking_id': cachedPaymentBookingId,
              'subject_name': cachedSubjectName,
              'tutor_id': cachedTutorId,
              'tutor_name': cachedTutorName,
              'tutor_price': cachedTutorPrice,
              'tutor_avatar': cachedTutorAvatar,
              'seconds_left': paymentRemainingSecs,
            },
          };
        });
        _startCountdown(paymentRemainingSecs,
            targetExpiresMs: cachedPaymentExpiresMs);
      } else {
        final String cachedBatchId =
            prefs.getString('active_instant_batch_id') ?? '';
        final int cachedExpiresMs =
            prefs.getInt('active_instant_expires_at_ms') ?? 0;
        final int localRemainingSecs =
            ((cachedExpiresMs - nowMs) / 1000).round();

        if (cachedBatchId.isNotEmpty && localRemainingSecs > 0 && mounted) {
          final bool cachedIsDirect =
              prefs.getBool('active_instant_is_direct') ?? false;
          final String cachedSubjectId =
              prefs.getString('active_instant_subject_id') ?? '0';
          final String cachedSubjectName =
              prefs.getString('active_instant_subject_name') ??
                  prefs.getString('active_direct_subject_name') ??
                  'Tutoría al instante';
          final int? cachedTutorId = prefs.getInt('active_direct_tutor_id');
          final String? cachedTutorName =
              prefs.getString('active_direct_tutor_name');

          setState(() {
            _isVisible = true;
            _isLoading = false;
            _activeData = {
              'type': 'batch',
              'data': {
                'batch_id': cachedBatchId,
                'subject_id': cachedSubjectId,
                'subject_name': cachedSubjectName.isNotEmpty
                    ? cachedSubjectName
                    : 'Tutoría al instante',
                'is_direct': cachedIsDirect,
                'direct_tutor_id': cachedTutorId,
                'direct_tutor_name': cachedTutorName,
              },
            };
          });
          _startCountdown(localRemainingSecs,
              targetExpiresMs: cachedExpiresMs);
        }
      }

      // 2) Sincronizar con el servidor en segundo plano
      final batchResult = await checkActiveBatch(token);

      if (batchResult['active'] == true) {
        final String phase = (batchResult['phase'] ?? '').toString();

        if (phase == 'payment_pending') {
          final now = DateTime.now().millisecondsSinceEpoch;
          int? backendTargetMs;
          if (batchResult['expires_at_ms'] != null) {
            backendTargetMs =
                int.tryParse(batchResult['expires_at_ms'].toString());
          } else if (batchResult['expires_at'] != null) {
            backendTargetMs = DateTime.tryParse(
                    batchResult['expires_at'].toString())
                ?.millisecondsSinceEpoch;
          }

          int secs;
          if (backendTargetMs != null && backendTargetMs > now) {
            secs = ((backendTargetMs - now) / 1000).ceil();
          } else {
            final rawSeconds = batchResult['seconds_left'];
            secs = (rawSeconds is num)
                ? rawSeconds.toInt()
                : (int.tryParse(rawSeconds?.toString() ?? '') ?? 300);
            backendTargetMs = now + (secs * 1000);
          }

          if (secs <= 0) {
            await ActiveInstantTutoringCard.clearActiveBatchLocally();
            if (mounted) {
              setState(() {
                _activeData = null;
                _isLoading = false;
              });
            }
            return;
          }

          await prefs.setInt(
              'active_payment_expires_at_ms', backendTargetMs);

          final bookingId =
              int.tryParse(batchResult['booking_id']?.toString() ?? '') ??
                  0;
          final tutorName =
              batchResult['tutor_name']?.toString() ?? 'Tutor';
          final subjectName =
              batchResult['subject_name']?.toString() ?? 'Tutoría al instante';
          final batchId = (batchResult['batch_id'] ?? '').toString();

          setState(() {
            _activeData = {
              'type': 'payment_pending',
              'data': {
                'batch_id': batchId,
                'booking_id': bookingId,
                'subject_name': subjectName,
                'tutor_name': tutorName,
                'tutor_id': batchResult['accepted_user_id'] ??
                    batchResult['target_tutor_id'],
                'seconds_left': secs,
              },
            };
            _isLoading = false;
            _isVisible = true;
          });
          _startCountdown(secs, targetExpiresMs: backendTargetMs);
          return;
        }

        if (phase == 'meet_ready') {
          final now = DateTime.now().millisecondsSinceEpoch;
          int? backendTargetMs;
          if (batchResult['expires_at_ms'] != null) {
            backendTargetMs =
                int.tryParse(batchResult['expires_at_ms'].toString());
          } else if (batchResult['expires_at'] != null) {
            backendTargetMs = DateTime.tryParse(
                    batchResult['expires_at'].toString())
                ?.millisecondsSinceEpoch;
          }

          int secs;
          if (backendTargetMs != null && backendTargetMs > now) {
            secs = ((backendTargetMs - now) / 1000).ceil();
          } else {
            final rawSeconds = batchResult['seconds_left'];
            secs = (rawSeconds is num)
                ? rawSeconds.toInt()
                : (int.tryParse(rawSeconds?.toString() ?? '') ?? 1200);
            backendTargetMs = now + (secs * 1000);
          }

          if (secs <= 0) {
            await ActiveInstantTutoringCard.clearActiveBatchLocally();
            if (mounted) {
              setState(() {
                _activeData = null;
                _isLoading = false;
              });
            }
            return;
          }

          final bookingId =
              int.tryParse(batchResult['booking_id']?.toString() ?? '') ??
                  0;
          final meetingLink =
              (batchResult['meeting_link'] ?? '').toString();
          final tutorName =
              batchResult['tutor_name']?.toString() ?? 'Tutor';
          final subjectName =
              batchResult['subject_name']?.toString() ?? 'Tutoría al instante';

          setState(() {
            _activeData = {
              'type': 'meet_ready',
              'data': {
                'booking_id': bookingId,
                'meeting_link': meetingLink,
                'subject_name': subjectName,
                'tutor_name': tutorName,
                'seconds_left': secs,
              },
            };
            _isLoading = false;
            _isVisible = true;
          });
          _startCountdown(secs,
              targetExpiresMs: backendTargetMs, maxClamp: 1800);
          return;
        }

        final String currentBatchId =
            (batchResult['batch_id'] ?? batchResult['id'] ?? '').toString();
        final String savedDirectBatchId =
            prefs.getString('active_direct_batch_id') ?? '';
        final String cachedInstantBatchId =
            prefs.getString('active_instant_batch_id') ?? '';

        final bool isDirect = batchResult['target_tutor_id'] != null ||
            (currentBatchId.isNotEmpty &&
                currentBatchId == savedDirectBatchId) ||
            (currentBatchId == cachedInstantBatchId &&
                (prefs.getBool('active_instant_is_direct') ?? false));

        int? directTutorId;
        String? directTutorName;
        if (isDirect) {
          directTutorId = batchResult['target_tutor_id'] is int
              ? batchResult['target_tutor_id'] as int
              : (int.tryParse(
                      batchResult['target_tutor_id']?.toString() ?? '') ??
                  prefs.getInt('active_direct_tutor_id'));
          directTutorName = batchResult['tutor_name']?.toString() ??
              prefs.getString('active_direct_tutor_name');
        }

        batchResult['is_direct'] = isDirect;
        batchResult['direct_tutor_id'] = directTutorId;
        batchResult['direct_tutor_name'] = directTutorName;

        String subjectName = (batchResult['subject_name'] ?? '').toString();
        if (subjectName.isEmpty || subjectName == 'Materia') {
          subjectName = prefs.getString('active_instant_subject_name') ??
              prefs.getString('active_direct_subject_name') ??
              '';
        }
        final rawSubId = batchResult['subject_id'];
        final int? subId = rawSubId is int
            ? rawSubId
            : int.tryParse(rawSubId?.toString() ?? '');
        if ((subjectName.isEmpty || subjectName == 'Materia') && subId != null) {
          try {
            final fetchedMap = await getSubjectNameById(token, subId);
            final rawName = fetchedMap['name'] ??
                (fetchedMap['data'] is Map ? fetchedMap['data']['name'] : null);
            if (rawName != null && rawName.toString().trim().isNotEmpty) {
              subjectName = rawName.toString().trim();
            }
          } catch (_) {}
        }
        batchResult['subject_name'] =
            subjectName.isNotEmpty ? subjectName : 'Tutoría al instante';

        final now = DateTime.now().millisecondsSinceEpoch;
        int? backendTargetMs;
        if (batchResult['expires_at_ms'] != null) {
          backendTargetMs =
              int.tryParse(batchResult['expires_at_ms'].toString());
        } else if (batchResult['expires_at'] != null) {
          backendTargetMs = DateTime.tryParse(
                  batchResult['expires_at'].toString())
              ?.millisecondsSinceEpoch;
        }

        int secs;
        if (backendTargetMs != null && backendTargetMs > now) {
          secs = ((backendTargetMs - now) / 1000).ceil();
        } else {
          final rawSeconds = batchResult['seconds_left'];
          secs = (rawSeconds is num)
              ? rawSeconds.toInt()
              : (int.tryParse(rawSeconds?.toString() ?? '') ?? 300);
          backendTargetMs = now + (secs * 1000);
        }

        if (!mounted) return;
        if (secs <= 0) {
          await ActiveInstantTutoringCard.clearActiveBatchLocally();
          setState(() {
            _activeData = null;
            _isLoading = false;
          });
          return;
        }

        await prefs.setInt(
            'active_instant_expires_at_ms', backendTargetMs);

        setState(() {
          _activeData = {
            'type': 'batch',
            'data': batchResult,
          };
          _isLoading = false;
        });
        _startCountdown(secs, targetExpiresMs: backendTargetMs);
        return;
      }

      await ActiveInstantTutoringCard.clearActiveBatchLocally();

      if (!mounted) return;
      _countdownTimer?.cancel();
      setState(() {
        _activeData = null;
        _isLoading = false;
      });
    } catch (e) {
      print('Error checking active instant tutoring: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading || !_isVisible || _activeData == null || _remainingSeconds <= 0) {
      return const SizedBox.shrink();
    }

    final cardType = _activeData!['type'] ?? 'batch';
    final batchData = _activeData!['data'] ?? {};
    final subjectName = (batchData['subject_name'] ?? 'Materia').toString();
    final bool isDirect = batchData['is_direct'] == true;
    final String? directTutorName =
        batchData['direct_tutor_name']?.toString() ?? batchData['tutor_name']?.toString();

    String statusHeader;
    Color primaryColor;
    Color gradientStart;
    Color gradientEnd;
    IconData leadingIcon;

    if (cardType == 'payment_pending') {
      statusHeader = 'Pago QR Pendiente';
      primaryColor = const Color(0xFFFB8500);
      gradientStart = const Color(0xFFFFF7ED);
      gradientEnd = const Color(0xFFFFEDD5);
      leadingIcon = Icons.qr_code_2_rounded;
    } else if (cardType == 'meet_ready') {
      statusHeader = 'Tutoría Activa';
      primaryColor = const Color(0xFF10B981);
      gradientStart = const Color(0xFFECFDF5);
      gradientEnd = const Color(0xFFD1FAE5);
      leadingIcon = Icons.videocam_rounded;
    } else {
      statusHeader = isDirect
          ? (directTutorName != null && directTutorName.trim().isNotEmpty
              ? 'Esperando a ${directTutorName.trim()}'
              : 'Esperando respuesta del tutor')
          : 'Buscando tutor';
      primaryColor = const Color(0xFFFB8500);
      gradientStart = const Color(0xFFFFF7ED);
      gradientEnd = const Color(0xFFFED7AA);
      leadingIcon = Icons.bolt_rounded;
    }

    final String displayName = directTutorName != null && directTutorName.trim().isNotEmpty
        ? '$subjectName • $directTutorName'
        : subjectName;

    return AnimatedOpacity(
      opacity: _isVisible ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 300),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [gradientStart, gradientEnd],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: primaryColor.withOpacity(0.35),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: primaryColor.withOpacity(0.18),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _navigateToActiveTutoring(context),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  // Icono compacto
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [primaryColor, primaryColor.withOpacity(0.85)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      leadingIcon,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Materia + Estado conciso con íconos
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Icon(
                              cardType == 'payment_pending'
                                  ? Icons.payment_rounded
                                  : (cardType == 'meet_ready'
                                      ? Icons.play_circle_fill_rounded
                                      : (isDirect
                                          ? Icons.person_search_rounded
                                          : Icons.radar_rounded)),
                              size: 14,
                              color: primaryColor,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                statusHeader,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: primaryColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: cardType == 'meet_ready'
                                ? const Color(0xFF065F46)
                                : const Color(0xFF78350F),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Badge con contador en tiempo real
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: (cardType == 'meet_ready'
                              ? const Color(0xFF065F46)
                              : const Color(0xFF78350F))
                          .withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.timer_outlined,
                          size: 15,
                          color: cardType == 'meet_ready'
                              ? const Color(0xFF065F46)
                              : const Color(0xFF78350F),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _formatCountdown(_remainingSeconds),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: cardType == 'meet_ready'
                                ? const Color(0xFF065F46)
                                : const Color(0xFF78350F),
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),

                  // Botón de cerrar compacto
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () {
                      setState(() => _isVisible = false);
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: cardType == 'meet_ready'
                            ? const Color(0xFF065F46)
                            : const Color(0xFF78350F),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _navigateToActiveTutoring(BuildContext context) {
    final cardType = _activeData!['type'] ?? 'batch';
    final batchData = _activeData!['data'] ?? {};

    if (cardType == 'payment_pending') {
      final tutor = TutorResponse(
        id: batchData['tutor_id'] is int
            ? batchData['tutor_id']
            : (int.tryParse(batchData['tutor_id']?.toString() ?? '') ?? 0),
        name: (batchData['tutor_name'] ?? 'Tutor').toString(),
        avatarUrl: (batchData['tutor_avatar'] ?? '').toString(),
        pricePerHour: (batchData['tutor_price'] ?? '').toString(),
      );
      final bookingId = batchData['booking_id'] is int
          ? batchData['booking_id']
          : (int.tryParse(batchData['booking_id']?.toString() ?? '') ?? 0);
      final batchId = int.tryParse(batchData['batch_id']?.toString() ?? '');
      final subjectName = (batchData['subject_name'] ?? 'Tutoría al instante').toString();

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => StudentPaymentScreen(
            tutor: tutor,
            subjectName: subjectName,
            bookingId: bookingId,
            batchId: batchId,
          ),
        ),
      ).then((_) {
        if (mounted) _checkActiveTutoring();
      });
      return;
    }

    if (cardType == 'meet_ready') {
      final meetUrl = (batchData['meeting_link'] ?? '').toString().trim();
      if (meetUrl.isNotEmpty) {
        final uri = Uri.tryParse(meetUrl.startsWith('http') ? meetUrl : 'https://$meetUrl');
        if (uri != null) {
          launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      }
      return;
    }

    final subjectId = batchData['subject_id']?.toString() ?? '0';
    final subjectName = batchData['subject_name'] ?? 'Tutoría al instante';
    final int secondsLeft = _remainingSeconds.clamp(1, 300);
    final String? batchId = batchData['batch_id']?.toString();
    final bool isDirect = batchData['is_direct'] == true;
    final int? directTutorId = batchData['direct_tutor_id'] is int
        ? batchData['direct_tutor_id'] as int
        : int.tryParse(batchData['direct_tutor_id']?.toString() ?? '');
    final String? directTutorName = batchData['direct_tutor_name']?.toString();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RadarSearchScreen(
          subjectId: subjectId,
          subjectName: subjectName,
          timerSeconds: secondsLeft,
          isRecovered: true,
          isDirect: isDirect,
          tutorId: isDirect ? directTutorId : null,
          tutorName: isDirect ? directTutorName : null,
          initialBatchId: batchId,
        ),
      ),
    ).then((_) {
      if (mounted) {
        _checkActiveTutoring();
      }
    });
  }
}
