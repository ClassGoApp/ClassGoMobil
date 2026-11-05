import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_projects/api_structure/api_service.dart';
import 'package:flutter_projects/provider/auth_provider.dart';
import 'package:flutter_projects/view/student/dashboard_student.dart';
import 'package:flutter_projects/view/student/instant_tutoring/widgets/radar_search_screen.dart';
import 'package:flutter_projects/view/student/reservations/services/reservations_service.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ActiveInstantTutoringCard extends StatefulWidget {
  const ActiveInstantTutoringCard({super.key});

  /// Notificador global para que cualquier pantalla avise al instante
  /// cuando se crea, cancela o finaliza una tutoría instantánea.
  static final ValueNotifier<int> refreshNotifier = ValueNotifier<int>(0);

  static void notifyRefresh() {
    refreshNotifier.value++;
  }

  static Future<void> saveActiveBatchLocally({
    required String batchId,
    required String subjectId,
    required String subjectName,
    required int secondsLeft,
    bool isDirect = false,
    int? tutorId,
    String? tutorName,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final int expiresAtMs =
        DateTime.now().millisecondsSinceEpoch + (secondsLeft.clamp(1, 300) * 1000);
    await prefs.setString('active_instant_batch_id', batchId);
    await prefs.setString('active_instant_subject_id', subjectId);
    await prefs.setString('active_instant_subject_name', subjectName);
    await prefs.setInt('active_instant_expires_at_ms', expiresAtMs);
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

  void _startCountdown(int initialSeconds) {
    _countdownTimer?.cancel();
    _remainingSeconds = initialSeconds.clamp(0, 300);
    if (_remainingSeconds <= 0) {
      setState(() {
        _activeData = null;
      });
      return;
    }
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        setState(() {
          _remainingSeconds = 0;
          _activeData = null;
        });
      } else {
        setState(() {
          _remainingSeconds--;
        });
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
      final String cachedBatchId =
          prefs.getString('active_instant_batch_id') ?? '';
      final int cachedExpiresMs =
          prefs.getInt('active_instant_expires_at_ms') ?? 0;
      final int nowMs = DateTime.now().millisecondsSinceEpoch;
      final int localRemainingSecs = ((cachedExpiresMs - nowMs) / 1000).round();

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
        _startCountdown(localRemainingSecs);
      }

      // 2) Sincronizar con el servidor en segundo plano
      final batchResult = await checkActiveBatch(token);

      if (batchResult['active'] == true) {
        final String currentBatchId =
            (batchResult['batch_id'] ?? batchResult['id'] ?? '').toString();
        final String savedDirectBatchId =
            prefs.getString('active_direct_batch_id') ?? '';

        final bool isDirect = batchResult['target_tutor_id'] != null ||
            (currentBatchId.isNotEmpty &&
                currentBatchId == savedDirectBatchId) ||
            (currentBatchId == cachedBatchId &&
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

        final rawSeconds = batchResult['seconds_left'];
        int secs = 300;
        if (rawSeconds is num) {
          secs = rawSeconds.toInt();
        } else if (rawSeconds != null) {
          secs = int.tryParse(rawSeconds.toString()) ?? 300;
        } else if (batchResult['expires_at'] != null) {
          final exp = DateTime.tryParse(batchResult['expires_at'].toString());
          if (exp != null) {
            secs = exp.difference(DateTime.now()).inSeconds;
          }
        }

        if (!mounted) return;
        if (secs <= 0) {
          await prefs.remove('active_instant_batch_id');
          await prefs.remove('active_instant_subject_id');
          await prefs.remove('active_instant_subject_name');
          await prefs.remove('active_instant_expires_at_ms');
          await prefs.remove('active_instant_is_direct');
          setState(() {
            _activeData = null;
            _isLoading = false;
          });
          return;
        }

        setState(() {
          _activeData = {
            'type': 'batch',
            'data': batchResult,
          };
          _isLoading = false;
        });
        _startCountdown(secs);
        return;
      }

      await prefs.remove('active_instant_batch_id');
      await prefs.remove('active_instant_subject_id');
      await prefs.remove('active_instant_subject_name');
      await prefs.remove('active_instant_expires_at_ms');
      await prefs.remove('active_instant_is_direct');
      await prefs.remove('active_direct_batch_id');
      await prefs.remove('active_direct_tutor_id');
      await prefs.remove('active_direct_tutor_name');
      await prefs.remove('active_direct_subject_name');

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

    final batchData = _activeData!['data'] ?? {};
    final subjectName = (batchData['subject_name'] ?? 'Materia').toString();
    final bool isDirect = batchData['is_direct'] == true;
    final String? directTutorName = batchData['direct_tutor_name']?.toString();
    final String statusHeader = isDirect
        ? (directTutorName != null && directTutorName.trim().isNotEmpty
            ? 'Esperando a ${directTutorName.trim()}'
            : 'Esperando respuesta del tutor')
        : 'Buscando tutor';

    return AnimatedOpacity(
      opacity: _isVisible ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 300),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFFF7ED), Color(0xFFFED7AA)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFFFB8500).withOpacity(0.35),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFB8500).withOpacity(0.18),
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
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFB8500), Color(0xFFFF6B00)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.bolt_rounded,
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
                              isDirect
                                  ? Icons.person_search_rounded
                                  : Icons.radar_rounded,
                              size: 14,
                              color: const Color(0xFFEA580C),
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                statusHeader,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFEA580C),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          subjectName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF78350F),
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
                      color: const Color(0xFF78350F).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.timer_outlined,
                          size: 15,
                          color: Color(0xFF78350F),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _formatCountdown(_remainingSeconds),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF78350F),
                            fontFeatures: [FontFeature.tabularFigures()],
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
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: Color(0xFF78350F),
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
    final batchData = _activeData!['data'] ?? {};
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
