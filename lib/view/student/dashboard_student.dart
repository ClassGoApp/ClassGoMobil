import 'dart:io';
import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_projects/view/tutor/features/home/widgets/solicitud_flexible_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_projects/styles/app_styles.dart';
import 'package:flutter_projects/base_components/custom_snack_bar.dart';
import 'package:flutter_projects/view/student/instant_tutoring/instant_tutoring_screen.dart';
import 'package:flutter_projects/view/student/serch_Tutor/search_tutors_screen.dart';
import 'package:flutter_projects/view/student/reservations/reservations_screen.dart';
import 'package:flutter_projects/view/student/reservations/materials/tutoring_details_sheet.dart';
import 'package:flutter_projects/view/student/reservations/services/reservations_service.dart';
import 'package:flutter_projects/view/student/widgets/student_bottom_nav.dart';
import 'package:flutter_projects/view/tutor/dashboard/widgets/dashboard_header.dart';
import 'package:flutter_projects/view/student/profile_screen_student.dart';
import 'package:flutter_projects/view/student/favorite_tutor/favorite_tutors_screen.dart';
import 'package:provider/provider.dart';
import 'package:flutter_projects/api_structure/api_service.dart';
import 'package:flutter_projects/provider/auth_provider.dart';
import 'package:flutter_projects/provider/locale_provider.dart';
import 'package:flutter_projects/l10n/app_localizations.dart';
import 'package:flutter_projects/view/student/services/profile_service.dart';
import 'package:flutter_projects/view/tutor/features/home/widgets/banner_terms_section.dart';
import 'package:intl/intl.dart';

import 'package:flutter_projects/view/components/animated_action_card.dart';
import 'package:flutter_projects/view/components/pulsing_book_icon.dart';
import 'package:flutter_projects/view/home/widgets/tutorial_carousel.dart';
import 'package:flutter_projects/view/student/widgets/active_instant_tutoring_card.dart';
import 'package:shimmer/shimmer.dart';

class DashboardStudent extends StatefulWidget {
  static final ValueNotifier<int> goHomeRefreshNotifier =
      ValueNotifier<int>(0);

  static void goToHomeAndRefresh() {
    goHomeRefreshNotifier.value++;
    ActiveInstantTutoringCard.notifyRefresh();
  }

  @override
  _DashboardStudentState createState() => _DashboardStudentState();
}

class _DashboardStudentState extends State<DashboardStudent>
    with WidgetsBindingObserver {
  int _selectedIndex = 0;
  String? profileImageUrl;
  List<ReservationItem> _allReservations = [];
  List<ReservationItem> _recentReservations = [];
  List<Map<String, dynamic>> _pendingFlexibleRequests = [];
  bool _isLoadingRecentReservations = true;
  DateTime? _targetBookingDate;
  late PageController _pageController;
  Timer? _liveSessionTimer;
  int _livePulseTick = 0;
  
  // Variables para el doble tap para salir
  DateTime? _lastBackPressedTime;
  static const Duration _exitDelay = Duration(seconds: 2);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    DashboardStudent.goHomeRefreshNotifier.addListener(_onGoHomeRefresh);
    _pageController = PageController(initialPage: _selectedIndex);
    _liveSessionTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_getActiveLiveReservation() != null) {
        setState(() {
          _livePulseTick++;
        });
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final int? userId = authProvider.userId;
      if (userId != null) {
        try {
          final img = await ProfileService.fetchProfileImage(userId);
          if (mounted) setState(() => profileImageUrl = img);
        } catch (_) {}
      }

      if (mounted) {
        await _loadRecentReservations();
        await _loadPendingFlexibleRequestsFromStorage();
      }
    });
  }

  Future<void> _loadPendingFlexibleRequestsFromStorage() async {
    // 1) Mostrar caché local inmediato
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      final jsonStr = prefs.getString('cached_pending_flexible_requests');
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(jsonStr);
        if (mounted) {
          setState(() {
            _pendingFlexibleRequests = decoded
                .map((item) => Map<String, dynamic>.from(item as Map))
                .toList();
          });
        }
      }
    } catch (e) {
      print('Error cargando caché de solicitudes flexibles en estudiante: $e');
    }

    // 2) Sincronizar fuente real desde BD (`GET /api/tutor-requests`)
    try {
      if (!mounted) return;
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;
      if (token == null || token.isEmpty) return;

      final response = await getTutorRequests(
        token,
        role: 'student',
        actionable: true,
      );

      if (response['success'] == true && response['requests'] is List) {
        final synced = (response['requests'] as List<dynamic>)
            .whereType<Map>()
            .map((raw) => Map<String, dynamic>.from(raw))
            .toList();

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
            'cached_pending_flexible_requests', jsonEncode(synced));

        if (mounted) {
          setState(() {
            _pendingFlexibleRequests = synced;
          });
        }
      }
    } catch (e) {
      print('Error sincronizando solicitudes directas desde API en estudiante: $e');
    }
  }

  Future<void> _removePendingFlexibleRequest(
      Map<String, dynamic> itemData) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      final jsonStr = prefs.getString('cached_pending_flexible_requests');
      List<dynamic> list = [];
      if (jsonStr != null && jsonStr.isNotEmpty) {
        try {
          list = jsonDecode(jsonStr);
        } catch (_) {}
      }

      var decodificado = itemData['data_tutor'];
      String? targetToken;
      if (decodificado != null) {
        if (decodificado is String) {
          try {
            var p = jsonDecode(decodificado);
            if (p is String) p = jsonDecode(p);
            decodificado = p;
          } catch (_) {}
        }
        if (decodificado is Map) {
          targetToken = decodificado['token']?.toString() ??
              decodificado['accept_token']?.toString();
        }
      }
      targetToken ??=
          itemData['token']?.toString() ?? itemData['accept_token']?.toString();

      if (targetToken != null && targetToken.isNotEmpty) {
        list.removeWhere((item) {
          if (item is Map) {
            var d = item['data_tutor'];
            String? t;
            if (d != null) {
              if (d is String) {
                try {
                  var p = jsonDecode(d);
                  if (p is String) p = jsonDecode(p);
                  d = p;
                } catch (_) {}
              }
              if (d is Map) {
                t = d['token']?.toString() ?? d['accept_token']?.toString();
              }
            }
            t ??=
                item['token']?.toString() ?? item['accept_token']?.toString();
            return t == targetToken;
          }
          return false;
        });
      } else {
        list.remove(itemData);
      }

      await prefs.setString(
          'cached_pending_flexible_requests', jsonEncode(list));
      await _loadPendingFlexibleRequestsFromStorage();
    } catch (e) {
      print('Error removiendo solicitud flexible en estudiante: $e');
    }
  }

  @override
  void dispose() {
    _liveSessionTimer?.cancel();
    DashboardStudent.goHomeRefreshNotifier.removeListener(_onGoHomeRefresh);
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
    super.dispose();
  }

  void _onGoHomeRefresh() {
    if (!mounted) return;
    if (_selectedIndex != 0) {
      setState(() => _selectedIndex = 0);
      if (_pageController.hasClients) {
        _pageController.jumpToPage(0);
      }
    }
    _loadRecentReservations();
    _loadPendingFlexibleRequestsFromStorage();
    ActiveInstantTutoringCard.notifyRefresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      print(
          '📱 [DashboardStudent] App reanudada desde segundo plano. Refrescando reservas y solicitudes...');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _loadRecentReservations();
          _loadPendingFlexibleRequestsFromStorage();
        }
      });
    }
  }

  void changeTab(int index) async {
    if (index == 2) {
      // 1. Validar si el estudiante aceptó términos y condiciones
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userData = authProvider.userData;
      final bool hasAcceptedTerms = userData?['user']?['terms_accepted'] == true ||
          userData?['user']?['terms_accepted_at'] != null;

      if (!hasAcceptedTerms) {
        CustomToast.show(
          context,
          'Debes aceptar los términos y condiciones de tutoría al instante para continuar.',
          isWarning: true,
        );
        return;
      }

      // 2. Validar si ya tiene una tutoría activa en curso o conflicto de horario
      final hasConflict =
          await ActiveInstantTutoringCard.checkAndShowActiveSessionModal(context);
      if (hasConflict) {
        return;
      }
    }

    if (!mounted) return;
    setState(() => _selectedIndex = index);
    if (_pageController.hasClients) {
      _pageController.jumpToPage(index);
    }
    if (index == 0) {
      ActiveInstantTutoringCard.notifyRefresh();
      _loadRecentReservations();
    }
  }

  void _openBookingAgenda(DateTime? date) {
    setState(() {
      _targetBookingDate = date ?? DateTime.now();
    });
    changeTab(1);
  }

  @override
  Widget build(BuildContext context) {
    final localeProvider = Provider.of<LocaleProvider>(context);
    final l10n = AppLocalizations.of(context)!;

    return Theme(
      data: AppTheme.studentLightTheme, // Aplicar tema específico para estudiante
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) async {
          // Si no estamos en Home (índice 0), navegar a Home
          if (_selectedIndex != 0) {
            changeTab(0);
            return;
          }
          
          // Si estamos en Home, verificar doble tap
          final now = DateTime.now();
          
          if (_lastBackPressedTime == null || 
              now.difference(_lastBackPressedTime!) > _exitDelay) {
            _lastBackPressedTime = now;
            
            if (mounted) {
              CustomToast.show(
                context,
                l10n.pressBackAgainToExit,
                showIcon: false,
              );
            }
            return;
          }
          
          // Doble tap detectado - cerrar la app
          if (Platform.isAndroid || Platform.isIOS) {
            exit(0);
          } else {
            SystemNavigator.pop();
          }
        },
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light,
            statusBarBrightness: Brightness.dark
          ),
          child: Scaffold(
          backgroundColor: AppColors.studentBackgroundLight,
          body: PageView(
            controller: _pageController,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              _buildHomeTab(Theme.of(context)), // Index 0
              _buildBookingsTab(), // Index 1
              const InstantTutoringScreen(), // Index 2
              _buildFavoritesTab(), // Index 3
              _buildProfileTab(), // Index 4
            ],
          ),
          bottomNavigationBar: StudentBottomNav(
            currentIndex: _selectedIndex,
            onTap: (index) {
              changeTab(index);
            },
            onCenterTap: () {
              changeTab(2);
            },
            homeLabel: l10n.homeNavigation,
            scheduleLabel: l10n.scheduleNavigation,
            favoritesLabel: l10n.favorites_nav,
            profileLabel: l10n.profile_nav,
          ),
        ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    final theme = Theme.of(context);
    switch (_selectedIndex) {
      case 0:
        return _buildHomeTab(theme);
      case 1:
        return _buildBookingsTab();
      case 2:
        return FavoriteTutorsScreen(showBottomNav: false);
      case 3:
        return ProfileScreen(showAppBar: false);
      default:
        return _buildHomeTab(theme);
    }
  }

  Widget _buildHomeTab(ThemeData theme) {
    final authProvider = Provider.of<AuthProvider>(context);
    final localeProvider = Provider.of<LocaleProvider>(context);
    final l10n = AppLocalizations.of(context)!;
    final userData = authProvider.userData;

    final String? fullName = userData != null &&
            userData['user'] != null &&
            userData['user']['profile'] != null
        ? userData['user']['profile']['full_name']
        : null;

    final hasAcceptedTerms = userData?['user']?['terms_accepted'] == true;
    final currentLocale = localeProvider.locale?.languageCode ?? 'es';

    final double statusBarHeight = MediaQuery.of(context).padding.top;

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: EdgeInsets.only(
            top: statusBarHeight + 15,
            left: 20,
            right: 20,
            bottom: 25,
          ),
          decoration: BoxDecoration(
            color: AppColors.studentHeaderBlue, // Azul marino para header
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(32),
              bottomRight: Radius.circular(32),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.studentHeaderBlue.withOpacity(0.3),
                blurRadius: 20,
                offset: const Offset(0, 10),
              )
            ],
          ),
          child: DashboardHeader(
            tutorName: fullName ?? l10n.defaultStudentName,
            profileImageUrl: profileImageUrl ??
                (userData != null &&
                        userData['user'] != null &&
                        userData['user']['profile'] != null
                    ? userData['user']['profile']['image']
                    : null),
            textColor: Colors.white,
            rating: 0.0,
            isVerified: false,
            isLoadingImage: false,
            isAvailable: false,
            onLogoutTap: () {
              final authProvider =
                  Provider.of<AuthProvider>(context, listen: false);
              authProvider.logout();
            },
            showRating: false,
            showVerified: false,
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Tarjeta de recuperación de tutoría activa (se oculta si ya está visible la tarjeta en vivo "Entrar al Meet")
                    if (_getActiveLiveReservation() == null) ...[
                      const Padding(
                        padding: EdgeInsets.fromLTRB(5, 0, 5, 0),
                        child: ActiveInstantTutoringCard(),
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (!hasAcceptedTerms) ...[
                      const SizedBox(height: 5),
                      const Align(
                        alignment: Alignment.topCenter,
                        child: BannerTermsSection(role: 'student'),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (_pendingFlexibleRequests.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      ..._pendingFlexibleRequests.map(
                        (data) => SolicitudFlexibleCard(
                          data: data,
                          onClose: () => _removePendingFlexibleRequest(data),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    _buildActiveLiveClassCard(),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: _buildQuickActions(l10n, theme),
                    ),
                    const SizedBox(height: 20),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: _buildRecentBookings(l10n, theme),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _loadRecentReservations() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;
    final userId = authProvider.userId;

    if (token == null || userId == null) {
      if (mounted) {
        setState(() {
          _allReservations = [];
          _recentReservations = [];
          _isLoadingRecentReservations = false;
        });
      }
      return;
    }
    try {
      final reservations =
          await ReservationsService.fetchUserReservations(token, userId);
      if (!mounted) return;

      setState(() {
        _allReservations = reservations;
        _recentReservations = ReservationsService.filterRecentReservations(
          reservations,
          now: DateTime.now(),
        );
        _isLoadingRecentReservations = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _allReservations = [];
          _recentReservations = [];
          _isLoadingRecentReservations = false;
        });
      }
    }
  }

  bool _isReservationActiveStatus(String rawStatus, {String meetingLink = ''}) {
    final st = rawStatus.trim().toLowerCase();
    if (st.isEmpty) return false;
    if (st.contains('cancel') ||
        st.contains('rechaz') ||
        st.contains('reject') ||
        st.contains('expir') ||
        st.contains('no_complet') ||
        st == '0' ||
        st == '3' ||
        st == '4') {
      return false;
    }
    if (meetingLink.trim().isNotEmpty &&
        (st == '2' || st.contains('pendient'))) {
      return true;
    }
    return st == '1' ||
        st == '6' ||
        st.contains('aceptad') ||
        st.contains('activ') ||
        st.contains('cursand') ||
        st == 'accepted' ||
        st == 'active';
  }

  ReservationItem? _getActiveLiveReservation() {
    final now = DateTime.now();
    for (final res in _allReservations) {
      final start = res.start;
      if (start == null) continue;
      if (!_isReservationActiveStatus(res.status,
          meetingLink: res.meetingLink)) {
        continue;
      }
      final end = res.end ?? start.add(const Duration(minutes: 20));
      if (!now.isBefore(start) && now.isBefore(end)) {
        return res;
      }
    }
    return null;
  }

  Future<void> _launchMeetingUrl(String rawUrl) async {
    final urlStr = rawUrl.trim();
    if (urlStr.isEmpty) {
      if (mounted) {
        CustomToast.show(
          context,
          'El enlace de la reunión aún no está disponible.',
          isSuccess: false,
        );
      }
      return;
    }
    final uri = Uri.tryParse(urlStr);
    if (uri == null) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (mounted) {
        CustomToast.show(
          context,
          'No se pudo abrir el enlace de la reunión',
          isSuccess: false,
        );
      }
    }
  }

  void _openReservationDetailsSheet(ReservationItem reservation) {
    final start = reservation.start;
    final end = reservation.end ?? start?.add(const Duration(minutes: 20));
    final startTime = start != null ? DateFormat('HH:mm').format(start) : '';
    final endTime = end != null ? DateFormat('HH:mm').format(end) : '';

    if (reservation.id == 0) {
      _openBookingAgenda(reservation.start);
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => TutoringDetailsSheet(
        bookingId: reservation.id,
        title: reservation.subjectName,
        subtitle: reservation.tutorName,
        canUpload: true,
        canEdit: true,
        date: start,
        startTime: startTime,
        endTime: endTime,
        status: reservation.status,
        meetingLink: reservation.meetingLink,
      ),
    );
  }

  Widget _buildActiveLiveClassCard() {
    final activeRes = _getActiveLiveReservation();
    if (activeRes == null) {
      return const SizedBox.shrink();
    }

    final now = DateTime.now();
    final start = activeRes.start!;
    final end = activeRes.end ?? start.add(const Duration(minutes: 20));
    final remainingSeconds = end.difference(now).inSeconds.clamp(0, 86400);
    if (remainingSeconds <= 0) {
      return const SizedBox.shrink();
    }

    final mins = (remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (remainingSeconds % 60).toString().padLeft(2, '0');
    final timeRange =
        '${DateFormat('HH:mm').format(start)} - ${DateFormat('HH:mm').format(end)}';
    final isPulseOn = _livePulseTick % 2 == 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF023047), Color(0xFF0F4C75)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF023047).withOpacity(0.28),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => _launchMeetingUrl(activeRes.meetingLink),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      // Badge parpadeante "EN VIVO"
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF4444).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: const Color(0xFFEF4444).withOpacity(0.6),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedOpacity(
                              opacity: isPulseOn ? 1.0 : 0.2,
                              duration: const Duration(milliseconds: 450),
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFEF4444),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              'EN VIVO',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.schedule_rounded,
                              size: 13,
                              color: Colors.white70,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              timeRange,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      // Contador regresivo en vivo
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFB8500).withOpacity(0.22),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.timer_outlined,
                              size: 14,
                              color: Color(0xFFFFB703),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '$mins:$secs',
                              style: const TextStyle(
                                color: Color(0xFFFFB703),
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              activeRes.subjectName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Tutor: ${activeRes.tutorName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: () =>
                            _launchMeetingUrl(activeRes.meetingLink),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryGreen,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        icon: const Icon(Icons.videocam_rounded, size: 18),
                        label: const Text(
                          'Entrar a Meet',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Builder(
                    builder: (ctx) {
                      final auth = Provider.of<AuthProvider>(ctx, listen: false);
                      final userEmail = (auth.userData?['user']?['email'] ??
                              auth.email ??
                              '')
                          .toString()
                          .trim();
                      if (userEmail.isEmpty) return const SizedBox.shrink();
                      return Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(top: 10),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.alternate_email_rounded,
                              size: 14,
                              color: Colors.white70,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Usa $userEmail para entrar directo sin pedir acceso',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActions(AppLocalizations l10n, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.quickActions,
          style: theme.textTheme.titleLarge?.copyWith(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : AppColors.blackColor,
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final isTablet = constraints.maxWidth >= 560;
            final isCompactTablet =
                isTablet && constraints.maxWidth < 760;
            final double cardIconSize = isCompactTablet ? 30 : (isTablet ? 34 : 40);

            final actionCards = [
              AnimatedActionCard(
                icon: Icons.search,
                title: l10n.searchTutors,
                subtitle: l10n.findExperts,
                themeColor: AppColors.primaryGreen,
                iconSize: cardIconSize,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => SearchTutorsScreen(),
                    ),
                  ).then((_) {
                    if (mounted) {
                      ActiveInstantTutoringCard.notifyRefresh();
                      _loadRecentReservations();
                    }
                  });
                },
              ),
              AnimatedActionCard(
                icon: Icons.calendar_today,
                title: l10n.myBookings,
                subtitle: l10n.viewSessions,
                themeColor: AppColors.lightBlueColor,
                iconSize: cardIconSize,
                onTap: () {
                  changeTab(1);
                },
              ),
              AnimatedActionCard(
                icon: Icons.favorite,
                title: l10n.favorites,
                subtitle: l10n.favoriteTutors,
                themeColor: AppColors.favoriteRed,
                iconSize: cardIconSize,
                onTap: () {
                  changeTab(3);
                },
              ),
              AnimatedActionCard(
                icon: Icons.person_rounded,
                title: l10n.profile,
                subtitle: l10n.profileSettings,
                themeColor: AppColors.profilePurple,
                iconSize: cardIconSize,
                onTap: () {
                  changeTab(4);
                },
              ),
            ];

            if (isTablet) {
              return GridView.builder(
                padding: const EdgeInsets.only(top: 16),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: actionCards.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  crossAxisSpacing: isCompactTablet ? 12 : 16,
                  mainAxisSpacing: 14,
                  mainAxisExtent: isCompactTablet ? 156 : 162,
                ),
                itemBuilder: (_, i) => actionCards[i],
              );
            }

            return GridView.count(
              padding: const EdgeInsets.only(top: 16),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.1,
              children: actionCards,
            );
          },
        ),
        const SizedBox(height: 24),
        const TutorialCarousel(),
      ],
    );
  }

  Widget _buildRecentBookingsSkeleton(bool isDark) {
    final baseColor =
        isDark ? const Color(0xFF1F2B38) : const Color(0xFFE6ECF1);
    final highlightColor =
        isDark ? const Color(0xFF2D3F52) : const Color(0xFFF5F8FA);
    final cardBg = isDark ? const Color(0xFF16212C) : Colors.white;

    return Column(
      children: List.generate(2, (index) {
        return Container(
          margin: EdgeInsets.only(bottom: index == 0 ? 12 : 0),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : const Color(0xFFE9EFF4),
            ),
          ),
          child: Shimmer.fromColors(
            baseColor: baseColor,
            highlightColor: highlightColor,
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: baseColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 150,
                        height: 14,
                        decoration: BoxDecoration(
                          color: baseColor,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: 105,
                        height: 11,
                        decoration: BoxDecoration(
                          color: baseColor,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: 180,
                        height: 10,
                        decoration: BoxDecoration(
                          color: baseColor,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 64,
                  height: 26,
                  decoration: BoxDecoration(
                    color: baseColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildRecentBookings(AppLocalizations l10n, ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.recentBookings,
          style: theme.textTheme.titleLarge?.copyWith(
            color: isDark ? Colors.white : AppColors.blackColor,
          ),
        ),
        const SizedBox(height: 16),
        if (_isLoadingRecentReservations)
          _buildRecentBookingsSkeleton(isDark)
        else if (_recentReservations.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: theme.cardTheme.color,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                if (!isDark)
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
              ],
              border: isDark ? Border.all(color: Colors.white10) : null,
            ),
            child: Column(
              children: [
                Icon(
                  Icons.info_outline,
                  size: 48,
                  color: AppColors.primaryGreen,
                ),
                SizedBox(height: 12),
                Text(
                  l10n.searchTutors,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : AppColors.blackColor,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.noRecentBookings,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: isDark ? Colors.white54 : AppColors.greyColor,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Center(
                  child: SizedBox(
                    width: 200,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => SearchTutorsScreen(),
                          ),
                        ).then((_) {
                          if (mounted) {
                            ActiveInstantTutoringCard.notifyRefresh();
                            _loadRecentReservations();
                          }
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryGreen,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Buscar Tutores',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                )
              ],
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.cardTheme.color,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                if (!isDark)
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
              ],
              border: isDark ? Border.all(color: Colors.white10) : null,
            ),
            child: Column(
              children: _recentReservations.map((reservation) {
                final start = reservation.start;
                final end = reservation.end ??
                    (start != null ? start.add(const Duration(minutes: 20)) : null);
                final formattedDate = start != null
                    ? DateFormat('dd MMM', 'es').format(start)
                    : 'Sin fecha';
                final startTimeStr =
                    start != null ? DateFormat('HH:mm').format(start) : '';
                final endTimeStr =
                    end != null ? DateFormat('HH:mm').format(end) : '';
                final timeRangeStr =
                    (startTimeStr.isNotEmpty && endTimeStr.isNotEmpty)
                        ? '$startTimeStr - $endTimeStr'
                        : startTimeStr;
                final isConfirmed = _isReservationActiveStatus(
                  reservation.status,
                  meetingLink: reservation.meetingLink,
                );

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: InkWell(
                    onTap: () => _openReservationDetailsSheet(reservation),
                    borderRadius: BorderRadius.circular(10),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.primaryGreen.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.calendar_today_outlined,
                            color: AppColors.primaryGreen,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                reservation.subjectName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? Colors.white
                                      : AppColors.blackColor,
                                ),
                              ),
                              if (reservation.tutorName.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  'Tutor: ${reservation.tutorName}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: isDark
                                        ? Colors.white70
                                        : AppColors.textLightSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  Icon(
                                    Icons.access_time_rounded,
                                    size: 13,
                                    color: isDark
                                        ? Colors.white54
                                        : AppColors.greyColor,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      timeRangeStr.isNotEmpty
                                          ? '$formattedDate • $timeRangeStr • ${reservation.status}'
                                          : '$formattedDate • ${reservation.status}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          theme.textTheme.bodyMedium?.copyWith(
                                        fontSize: 12,
                                        color: isDark
                                            ? Colors.white54
                                            : AppColors.greyColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (isConfirmed) ...[
                          const SizedBox(width: 8),
                          TextButton.icon(
                            onPressed: () =>
                                _launchMeetingUrl(reservation.meetingLink),
                            style: TextButton.styleFrom(
                              backgroundColor:
                                  AppColors.primaryGreen.withOpacity(0.14),
                              foregroundColor: AppColors.primaryGreen,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: const Icon(Icons.videocam_rounded, size: 15),
                            label: const Text(
                              'Meet',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ] else
                          Icon(
                            Icons.chevron_right_rounded,
                            color: isDark ? Colors.white38 : AppColors.greyColor,
                            size: 20,
                          ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }

  Widget _buildBookingsTab() {
  final double statusBarHeight = MediaQuery.of(context).padding.top;

  return AnnotatedRegion<SystemUiOverlayStyle>(
    value: const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
    child: Padding(
      padding: EdgeInsets.only(
        top: statusBarHeight + 15,
        left: 16,
        right: 16,
      ),
      child: ReservationsContent(
        initialDate: _targetBookingDate,
      ),
    ),
  );
}
  Widget _buildSubjectsTab(AppLocalizations l10n) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      children: [
        SizedBox(height: MediaQuery.of(context).padding.top + 20),
        Expanded(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.menu_book_rounded,
                  size: 64,
                  color: AppColors.greyColor,
                ),
                SizedBox(height: 16),
                Text(
                  l10n.subjectsTabTitle,
                  style: theme.textTheme.titleLarge?.copyWith(
                      color: theme.textTheme.titleLarge?.color ??
                          AppColors.blackColor),
                ),
                SizedBox(height: 8),
                Text(
                  l10n.subjectsTabSubtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: isDark ? Colors.white54 : AppColors.greyColor,
                    fontSize: 16,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFavoritesTab() {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final double statusBarHeight = MediaQuery.of(context).padding.top;

    return Column(
      children: [
        // Header azul marino
        Container(
          width: double.infinity,
          padding: EdgeInsets.only(
            top: statusBarHeight + 15,
            left: 20,
            right: 20,
            bottom: 25,
          ),
          decoration: BoxDecoration(
            color: AppColors.headerLight,
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(32),
              bottomRight: Radius.circular(32),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.headerLight.withOpacity(0.4),
                blurRadius: 20,
                offset: const Offset(0, 10),
              )
            ],
          ),
          child: Text(
            l10n.favoriteTutors,
            style: theme.textTheme.titleLarge?.copyWith(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
              fontFamily: 'outfit',
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: FavoriteTutorsContent(isSelected: _selectedIndex == 3),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileTab() {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final double statusBarHeight = MediaQuery.of(context).padding.top;

    return Column(
      children: [
        // Header azul marino
        Container(
          width: double.infinity,
          padding: EdgeInsets.only(
            top: statusBarHeight + 15,
            left: 20,
            right: 20,
            bottom: 25,
          ),
          decoration: BoxDecoration(
            color: AppColors.headerLight,
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(32),
              bottomRight: Radius.circular(32),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.headerLight.withOpacity(0.4),
                blurRadius: 20,
                offset: const Offset(0, 10),
              )
            ],
          ),
          child: Row(
            children: [
              PulsingBookIcon(
                color: Colors.white,
                size: 28,
                duration: const Duration(milliseconds: 1500),
              ),
              const SizedBox(width: 12),
              Text(
                l10n.myProfile,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'outfit',
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ProfileScreen(showAppBar: false),
        ),
      ],
    );
  }
}
