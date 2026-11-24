import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_projects/styles/app_styles.dart';
import 'package:flutter_projects/view/student/reservations/services/TutorReviewDto.dart';
import 'package:video_player/video_player.dart';
import 'dart:ui';
import 'package:flutter_projects/view/student/reservations/request_schedule_screen.dart';
import 'package:flutter_projects/view/student/reservations/widgets/confirm_booking_modal.dart';
import 'package:flutter_projects/view/student/reservations/services/tutor_reviews_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:provider/provider.dart';
import 'package:flutter_projects/provider/auth_provider.dart';
import 'package:flutter_projects/view/student/reservations/widgets/tutor_reviews_section.dart';
import 'package:flutter_projects/api_structure/api_service.dart';
import 'package:flutter_projects/view/student/instant_tutoring/widgets/radar_search_screen.dart';
import 'package:flutter_projects/view/student/widgets/active_instant_tutoring_card.dart';
import 'package:flutter_projects/base_components/custom_snack_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ReservationTutorProfileScreen extends StatefulWidget {
  final String tutorId;
  final String tutorName;
  final String tutorImage;
  final String tutorVideo;
  final String description;
  final double rating;
  final List<Map<String, dynamic>> subjects;
  final int completedCourses;

  //Reviews
  final List<Map<String, dynamic>> reviews;

  // Idiomas por defecto
  final List<String> languages;
  final String? tagline;
  final double? price;

  const ReservationTutorProfileScreen({
    Key? key,
    required this.tutorId,
    required this.tutorName,
    required this.tutorImage,
    required this.tutorVideo,
    required this.description,
    required this.rating,
    required this.subjects,
    required this.completedCourses,
    this.languages = const ['Español', 'Inglés'],
    this.tagline = '',
    this.price,
    this.reviews = const [],
  }) : super(key: key);

  @override
  _ReservationTutorProfileScreenState createState() =>
      _ReservationTutorProfileScreenState();

  /// Abre directamente el selector de materia para solicitar Tutoría al Instante con este tutor.
  static Future<void> openInstantTutoringSelector(
    BuildContext context, {
    required String tutorId,
    required String tutorName,
    required List<Map<String, dynamic>> subjects,
  }) =>
      _ReservationTutorProfileScreenState.launchInstantTutoringForTutor(
        context,
        rawTutorId: tutorId,
        tutorName: tutorName,
        rawSubjects: subjects,
      );
}

class _ReservationTutorProfileScreenState
    extends State<ReservationTutorProfileScreen> {
  late VideoPlayerController _videoController;
  bool _isVideoInitialized = false;
  final ScrollController _scrollController = ScrollController();
  bool _areAllSubjectsShown = false;
  static const int _initialSubjectCount = 6;
  static final _cacheManager = DefaultCacheManager();
  int _selectedTabIndex = 0;
  List<TutorReviewDto> reviewList =
      new List<TutorReviewDto>.empty(growable: true);
  late String _resolvedTutorImage;
  double? _resolvedPrice;

  String _displaySubjectName(dynamic subject) {
    try {
      String name;
      if (subject is String) {
        name = subject;
      } else if (subject is Map && subject.containsKey('name')) {
        name = subject['name']?.toString() ?? '';
      } else {
        name = subject.toString();
      }
      final idx = name.indexOf('-');
      if (idx >= 0 && idx < name.length - 1) {
        return name.substring(idx + 1).trim();
      }
      return name;
    } catch (_) {
      return subject.toString();
    }
  }

  void listReviews() {
    reviewList.clear();
    for (var review in widget.reviews) {
      reviewList.add(TutorReviewDto.fromJson(review));
    }
  }

  @override
  void initState() {
    super.initState();
    _resolvedTutorImage = widget.tutorImage;
    _resolvedPrice = widget.price;
    _initializeVideo();
    listReviews();
    _fetchReviews();
    _resolveMissingTutorInfo();
  }

  Future<void> _resolveMissingTutorInfo() async {
    if (_resolvedPrice != null && _resolvedTutorImage.startsWith('http')) {
      return;
    }
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;
      final response = await getVerifiedTutorsPhotos(token);
      if (response['data'] is List) {
        final int? targetId = int.tryParse(widget.tutorId);
        for (final item in (response['data'] as List)) {
          if (item is Map && item['id'] != null) {
            final int? itemId = item['id'] is int
                ? item['id'] as int
                : int.tryParse(item['id'].toString());
            if (targetId != null && itemId == targetId) {
              if (!mounted) return;
              setState(() {
                final String img = item['profile_image']?.toString() ?? '';
                if (!_resolvedTutorImage.startsWith('http') && img.isNotEmpty) {
                  _resolvedTutorImage = img;
                }
                if (_resolvedPrice == null && item['price'] != null) {
                  _resolvedPrice = item['price'] is num
                      ? (item['price'] as num).toDouble()
                      : double.tryParse(item['price'].toString());
                }
              });
              break;
            }
          }
        }
      }
    } catch (_) {}
  }

  void _initializeVideo() async {
    if (widget.tutorVideo.isEmpty) return;

    try {
      final fileInfo = await _cacheManager.getFileFromCache(widget.tutorVideo);

      if (fileInfo != null) {
        _videoController = VideoPlayerController.file(fileInfo.file);
      } else {
        final downloadedFile =
            await _cacheManager.downloadFile(widget.tutorVideo);
        _videoController = VideoPlayerController.file(downloadedFile.file);
      }

      await _videoController.initialize();
      if (mounted) {
        setState(() {
          _isVideoInitialized = true;
        });
      }
    } catch (e) {
      print('Error al inicializar el video: $e');
    }
  }

  @override
  void dispose() {
    try {
      _videoController.dispose();
    } catch (_) {}
    _scrollController.dispose();
    super.dispose();
  }

  Widget _buildStyledChip(dynamic label) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.blueColor.withOpacity(0.9),
            AppColors.blueColor.withOpacity(0.7),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(
          color: AppColors.blueColor.withOpacity(0.3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.blueColor.withOpacity(0.3),
            spreadRadius: 1,
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        _displaySubjectName(label),
        style: TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double avatarRadius = 54;
    final double videoHeight = 210;
    // Ajusto headerHeight para dejar más espacio debajo del nombre
    // así los recuadros de estadísticas quedan claramente debajo del texto
    final double headerHeight = videoHeight + avatarRadius + 80;
    return NotificationListener<OverscrollNotification>(
      onNotification: (notification) {
        if (notification.dragDetails != null &&
            notification.dragDetails!.delta.dy > 15) {
          Navigator.of(context).pop();
        }
        return true;
      },
      child: Scaffold(
        // Fondo claro y elegante (predomina el blanco)
        backgroundColor: AppColors.backgroundLight,
        body: Stack(
          children: [
            ScrollConfiguration(
              behavior: NoGlowScrollBehavior(),
              child: SingleChildScrollView(
                controller: _scrollController,
                physics: ClampingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Header con video, avatar, nombre y lema
                    Container(
                      width: double.infinity,
                      height: headerHeight,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: double.infinity,
                            height: videoHeight,
                            color: AppColors.backgroundLight,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                if (_isVideoInitialized)
                                  _videoController.value.aspectRatio > 1.1
                                      ? SizedBox.expand(
                                          child: FittedBox(
                                            fit: BoxFit.cover,
                                            child: SizedBox(
                                              width: _videoController
                                                  .value.size.width,
                                              height: _videoController
                                                  .value.size.height,
                                              child:
                                                  VideoPlayer(_videoController),
                                            ),
                                          ),
                                        )
                                      : Stack(
                                          alignment: Alignment.center,
                                          children: [
                                            SizedBox.expand(
                                              child: _resolvedTutorImage
                                                      .startsWith('http')
                                                  ? Image.network(
                                                      _resolvedTutorImage,
                                                      fit: BoxFit.cover,
                                                    )
                                                  : Image.asset(
                                                      AppImages
                                                          .placeHolderImage,
                                                      fit: BoxFit.cover,
                                                    ),
                                            ),
                                            ClipRRect(
                                              child: BackdropFilter(
                                                filter: ImageFilter.blur(
                                                    sigmaX: 10, sigmaY: 10),
                                                child: Container(
                                                  color: Colors.black
                                                      .withOpacity(0.2),
                                                ),
                                              ),
                                            ),
                                            SizedBox.expand(
                                              child: FittedBox(
                                                fit: BoxFit.contain,
                                                child: SizedBox(
                                                  width: _videoController
                                                      .value.size.width,
                                                  height: _videoController
                                                      .value.size.height,
                                                  child: VideoPlayer(
                                                      _videoController),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                if (!_isVideoInitialized)
                                  Center(
                                    child: Image.asset(
                                      'assets/images/ave_animada.gif',
                                      width: 80,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (_isVideoInitialized)
                            Positioned.fill(
                              child: Center(
                                child: GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      if (_videoController.value.isPlaying) {
                                        _videoController.pause();
                                      } else {
                                        _videoController.play();
                                      }
                                    });
                                  },
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.35),
                                      shape: BoxShape.circle,
                                    ),
                                    padding: EdgeInsets.all(16),
                                    child: Icon(
                                      _videoController.value.isPlaying
                                          ? Icons.pause
                                          : Icons.play_arrow,
                                      color: Colors.white,
                                      size: 40,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          Positioned(
                            top: videoHeight,
                            left: 0,
                            right: 0,
                            child: Container(
                              color: AppColors.backgroundLight,
                              height: avatarRadius + 40,
                            ),
                          ),
                          // Avatar centrado con check de verificación
                          Positioned(
                            top: videoHeight - avatarRadius,
                            left: 0,
                            right: 0,
                            child: Center(
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Hero(
                                    tag:
                                        'reservation-tutor-image-${widget.tutorId}',
                                    child: Container(
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                            color: AppColors.dividerLight,
                                            width: 3),
                                      ),
                                      child: CircleAvatar(
                                        radius: avatarRadius,
                                        backgroundColor: AppColors.cardLight,
                                        backgroundImage: _resolvedTutorImage
                                                .startsWith('http')
                                            ? CachedNetworkImageProvider(
                                                _resolvedTutorImage)
                                            : const AssetImage(
                                                    AppImages.placeHolderImage)
                                                as ImageProvider,
                                      ),
                                    ),
                                  ),
                                  // Check de verificación
                                  Positioned(
                                    right: 4,
                                    bottom: 4,
                                    child: Container(
                                      padding: EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: Colors.green,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                            color: AppColors.cardLight,
                                            width: 2),
                                      ),
                                      child: Icon(
                                        Icons.check,
                                        color: Colors.white,
                                        size: 16,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // Nombre y detalle centrados debajo de la foto
                          Positioned(
                            top: videoHeight + avatarRadius + 8,
                            left: 0,
                            right: 0,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Text(
                                  widget.tutorName,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textLightPrimary,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (widget.tagline != null &&
                                    widget.tagline!.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      top: 6.0,
                                      bottom: 4.0,
                                      left: 24.0,
                                      right: 24.0,
                                    ),
                                    child: Text(
                                      widget.tagline!,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: AppColors.textLightSecondary,
                                        fontWeight: FontWeight.w400,
                                        letterSpacing: 0.2,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 20),
                    _buildStatistics(),
                    SizedBox(height: 20),
                    _buildTabs(),
                    SizedBox(height: 20),
                    if (_selectedTabIndex == 0) ...[
                      _buildMaterias(),
                      SizedBox(height: 18),
                      Align(
                        alignment: Alignment.center,
                        child: _buildIdiomas(),
                      ),
                      SizedBox(height: 20),
                      _buildDescription(widget.description),
                    ] else ...[
                      _buildReviews(),
                    ],
                    SizedBox(height: 100),
                  ],
                ),
              ),
            ),
            // Botón de back posicionado de forma absoluta
            Positioned(
              top: 32,
              left: 12,
              child: SafeArea(
                child: IconButton(
                  icon: Container(
                    padding: EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.4),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.arrow_back,
                        color: AppColors.textLightPrimary),
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar:
            _buildBottomBar(context, widget.tutorName, widget.tutorImage),
      ),
    );
  }

  Widget _buildStatistics() {
    String averageRating = "0.0"; // Valor por defecto

    if (reviewList.isNotEmpty) {
      // fold(valorInicial, (acumulador, elementoActual) => acumulador + elementoActual.propiedad)
      double totalSum = reviewList.fold(0.0, (sum, item) => sum + item.rating);

      // Dividimos y formateamos a un solo decimal (ej: 4.8)
      double average = totalSum / reviewList.length;
      averageRating = average.toStringAsFixed(1);
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: _buildStatCard(
              Icons.star,
              averageRating,
              'Calificación',
              Colors.amber,
            ),
          ),
          SizedBox(width: 10),
          Expanded(
            child: _buildStatCard(
              Icons.rate_review,
              reviewList.length.toString(),
              'Reseñas',
              AppColors.blueColor,
            ),
          ),
          SizedBox(width: 10),
          Expanded(
            child: _buildStatCard(
              Icons.school,
              '${widget.completedCourses}',
              'Clases',
              AppColors.orangeprimary,
            ),
          ),
          SizedBox(width: 10),
          Expanded(
            child: _buildStatCard(
              Icons.menu_book,
              '${widget.completedCourses}/18',
              'Cursos',
              Colors.green,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
      IconData icon, String value, String label, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.cardLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.dividerLight,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 22),
          SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textLightPrimary,
              ),
              maxLines: 1,
            ),
          ),
          SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textLightSecondary,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildTabs() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _selectedTabIndex = 0),
              child: Container(
                padding: EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: _selectedTabIndex == 0
                          ? AppColors.blueColor
                          : Colors.transparent,
                      width: 3,
                    ),
                  ),
                ),
                child: Text(
                  'Información',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: _selectedTabIndex == 0
                        ? FontWeight.bold
                        : FontWeight.normal,
                    color: _selectedTabIndex == 0
                        ? AppColors.textLightPrimary
                        : AppColors.textLightSecondary,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() => _selectedTabIndex = 1);
                _fetchReviews();
              },
              child: Container(
                padding: EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: _selectedTabIndex == 1
                          ? AppColors.blueColor
                          : Colors.transparent,
                      width: 3,
                    ),
                  ),
                ),
                child: Text(
                  'Reseñas (${reviewList.length.toString()})',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: _selectedTabIndex == 1
                        ? FontWeight.bold
                        : FontWeight.normal,
                    color: _selectedTabIndex == 1
                        ? AppColors.textLightPrimary
                        : AppColors.textLightSecondary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMaterias() {
    final displayedSubjects = _areAllSubjectsShown
        ? widget.subjects
        : widget.subjects.take(_initialSubjectCount).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.blueColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.menu_book,
                        color: AppColors.blueColor, size: 18),
                  ),
                  SizedBox(width: 10),
                  Text(
                    'Materias que imparte',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textLightPrimary),
                  ),
                ],
              ),
              if (widget.subjects.length > _initialSubjectCount)
                TextButton(
                  child: Text(
                    _areAllSubjectsShown ? 'Ver menos' : 'Ver más...',
                    style: TextStyle(
                      color: AppColors.orangeprimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  onPressed: () {
                    setState(() {
                      _areAllSubjectsShown = !_areAllSubjectsShown;
                    });
                  },
                ),
            ],
          ),
        ),
        SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.cardLight,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.dividerLight,
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 6,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            padding: EdgeInsets.all(16),
            child: Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              alignment: WrapAlignment.start,
              children: displayedSubjects.map((subject) {
                return _buildStyledChip(subject);
              }).toList(),
            ),
          ),
        ),
        if (widget.subjects.length > _initialSubjectCount &&
            !_areAllSubjectsShown)
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Text(
              '${widget.subjects.length - _initialSubjectCount} materias más disponibles',
              style: TextStyle(
                color: AppColors.textLightSecondary,
                fontSize: 12,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildIdiomas() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.language, color: Colors.green, size: 18),
              ),
              SizedBox(width: 10),
              Text(
                'Idiomas',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textLightPrimary),
              ),
            ],
          ),
        ),
        SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.cardLight,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.dividerLight,
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 6,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            padding: EdgeInsets.all(16),
            child: Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              alignment: WrapAlignment.start,
              children: widget.languages.map((lang) {
                return _buildStyledChip(lang);
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDescription(String description) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Card(
        color: AppColors.cardLight,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: SizedBox(
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.all(18.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Acerca del Tutor',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1D1E),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textLightPrimary,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReviews() {
    return TutorReviewsSection(
      reviewList: reviewList,
      onReviewSubmitted: (rating, comment) {
        _submitReview(rating, comment);
      },
    );
  }

  // Enviar reseña del tutor
  Future<void> _submitReview(double rating, String comment) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;
      final userId = authProvider.userId;

      if (token == null || userId == null) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Debes iniciar sesión para publicar una reseña')),
        );
        return;
      }

      final result = await TutorReviewsService.submitReview(
        token: token,
        userId: userId,
        tutorId: widget.tutorId,
        rating: rating,
        comment: comment,
      );

      Navigator.pop(context); // Close loading dialog

      if (result['ok'] != false) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Reseña publicada con éxito')),
        );
        // Refresh reviews list
        _fetchReviews();
      } else {
        final errorMsg = result['message'] ?? 'Error al publicar la reseña';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMsg)),
        );
      }
    } catch (e) {
      Navigator.pop(context); // Close loading dialog
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Error al enviar la reseña. Inténtalo de nuevo.')),
      );
    }
  }

  // Cargar las reseñas del tutor
  Future<void> _fetchReviews() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;
      if (token == null) return;

      final reviews =
          await TutorReviewsService.fetchReviews(token, widget.tutorId);

      if (mounted) {
        setState(() {
          reviewList = reviews;
        });
      }
    } catch (e) {
      print("Error fetching reviews: $e");
    }
  }

  Widget _buildBottomBar(
      BuildContext context, String tutorName, String tutorImage) {
    return Container(
      decoration: BoxDecoration(
        // Azul sólido para el panel inferior (no transparente)
        color: AppColors.primaryGreen,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 30,
            offset: Offset(0, -10),
            spreadRadius: -5,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            // Aseguramos que el color interno coincida con la decoración exterior
            color: AppColors.primaryGreen,
            padding: EdgeInsets.fromLTRB(
                16, 20, 16, 20 + MediaQuery.of(context).padding.bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                ((_resolvedPrice ?? widget.price) != null)
                                    ? '\Bs ${(_resolvedPrice ?? widget.price)!.toStringAsFixed(2)}'
                                    : 'Bs 15',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(width: 4),
                              Text(
                                '/ tutoría',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.white.withOpacity(0.8),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(Icons.timer_outlined,
                                  size: 16,
                                  color: Colors.white.withOpacity(0.8)),
                              SizedBox(width: 4),
                              Text(
                                '20 min',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.white.withOpacity(0.8),
                                ),
                              ),
                              SizedBox(width: 12),
                              Icon(Icons.verified,
                                  size: 16, color: AppColors.blueColor),
                              SizedBox(width: 4),
                              Text(
                                'Tutor verificado',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.white.withOpacity(0.8),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.orangeprimary.withOpacity(0.3),
                              blurRadius: 8,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => RequestScheduleScreen(
                                  tutorId: int.tryParse(widget.tutorId),
                                  tutorName: widget.tutorName,
                                  tutorImage: _resolvedTutorImage,
                                  subjects: widget.subjects,
                                ),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.orangeprimary,
                            padding: EdgeInsets.symmetric(vertical: 12),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.schedule,
                                  color: Colors.white, size: 20),
                              SizedBox(width: 8),
                              Text(
                                'Solicitar horario',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 8,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          onPressed: () {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (context) => ConfirmBookingModal(
                                tutorName: widget.tutorName,
                                tutorImage: _resolvedTutorImage,
                                subjects: widget.subjects,
                                tagline: widget.tagline,
                                tutorId: int.tryParse(widget.tutorId) ?? 1,
                                subjectId: 1,
                                price: _resolvedPrice ?? widget.price,
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(vertical: 12),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.calendar_today_outlined,
                                  color: AppColors.primaryGreen, size: 18),
                              SizedBox(width: 8),
                              Text(
                                'Reservar',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primaryGreen,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                // ⚡ NUEVO: Botón de Tutoría Instantánea
                SizedBox(height: 12),
                _buildInstantTutoringButton(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ⚡ Widget del botón de Tutoría Instantánea
  Widget _buildInstantTutoringButton(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFFB8500), Color(0xFFFF6B00)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Color(0xFFFB8500).withOpacity(0.3),
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          ElevatedButton(
            onPressed: () => _onInstantTutoringPressed(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              padding: EdgeInsets.symmetric(vertical: 12),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.bolt_rounded, color: Colors.white, size: 22),
                SizedBox(width: 8),
                Text(
                  'Tutoría al Instante',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
          // Badge "NUEVO"
          Positioned(
            top: 4,
            right: 8,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Color(0xFFEF4444),
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 3,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              child: Text(
                'NUEVO',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _formatSubjectNameStatic(dynamic subject) {
    try {
      String name;
      if (subject is String) {
        name = subject;
      } else if (subject is Map && subject.containsKey('name')) {
        name = subject['name']?.toString() ?? '';
      } else {
        name = subject.toString();
      }
      final idx = name.indexOf('-');
      if (idx >= 0 && idx < name.length - 1) {
        return name.substring(idx + 1).trim();
      }
      return name;
    } catch (_) {
      return subject.toString();
    }
  }

  static int? _extractSubjectIdStatic(dynamic subject) {
    try {
      if (subject == null) return null;
      if (subject is Map) {
        final keys = [
          'id',
          'subject_id',
          'id_subget',
          'id_subjet',
          'subget_id'
        ];
        for (final k in keys) {
          if (subject.containsKey(k) && subject[k] != null) {
            final val = subject[k].toString();
            final n = int.tryParse(val);
            if (n != null) return n;
          }
        }
        if (subject['subject'] is Map) {
          final nestedId = _extractSubjectIdStatic(subject['subject']);
          if (nestedId != null) return nestedId;
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // ⚡ Lógica del botón de Tutoría Instantánea (reutilizable desde el perfil y desde TutorCard)
  Future<void> _onInstantTutoringPressed(BuildContext context) =>
      launchInstantTutoringForTutor(
        context,
        rawTutorId: widget.tutorId,
        tutorName: widget.tutorName,
        rawSubjects: widget.subjects,
      );

  static Future<void> launchInstantTutoringForTutor(
    BuildContext context, {
    required String rawTutorId,
    required String tutorName,
    required List<Map<String, dynamic>> rawSubjects,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';

      if (token.isEmpty) {
        _showStaticSnackBar(context, 'Debes iniciar sesión');
        return;
      }

      final tutorId = int.tryParse(rawTutorId) ?? 0;
      if (tutorId == 0) {
        _showStaticSnackBar(context, 'Error: ID de tutor inválido');
        return;
      }

      // Validar términos y condiciones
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

      // Validar que el estudiante no tenga ya una tutoría en curso en este horario
      final hasConflict =
          await ActiveInstantTutoringCard.checkAndShowActiveSessionModal(
              context);
      if (hasConflict || !context.mounted) {
        return;
      }

      // 1. Extraer materias propias del tutor desde rawSubjects (las mismas del perfil)
      final List<Map<String, dynamic>> normalizedSubjects = [];
      final Set<int> seenIds = {};

      for (final raw in rawSubjects) {
        final id = _extractSubjectIdStatic(raw);
        final name = _formatSubjectNameStatic(raw).trim();
        if (id != null && name.isNotEmpty && !seenIds.contains(id)) {
          seenIds.add(id);
          normalizedSubjects.add({
            'id': id,
            'name': name,
          });
        }
      }

      // 2. Si rawSubjects vino vacío o sin IDs, consultar endpoint filtrado por user_id del tutor
      if (normalizedSubjects.isEmpty) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => const Center(
            child: CircularProgressIndicator(color: Color(0xFFFB8500)),
          ),
        );

        final apiSubjects = await getTutorSubjectsForInstant(token, tutorId);

        if (context.mounted) {
          Navigator.pop(context); // Cerrar loading
        }

        for (final item in apiSubjects) {
          final subjectData = item['subject'] is Map
              ? Map<String, dynamic>.from(item['subject'])
              : item;
          final id = _extractSubjectIdStatic(subjectData) ??
              _extractSubjectIdStatic(item);
          final name = _formatSubjectNameStatic(subjectData).trim();
          if (id != null && name.isNotEmpty && !seenIds.contains(id)) {
            seenIds.add(id);
            normalizedSubjects.add({
              'id': id,
              'name': name,
            });
          }
        }
      }

      if (!context.mounted) return;

      if (normalizedSubjects.isEmpty) {
        _showStaticSnackBar(
            context, 'Este tutor no tiene materias disponibles');
        return;
      }

      // Mostrar modal idéntico a Web con las materias exclusivas del tutor
      _showSubjectSelectorModalStatic(
        context,
        normalizedSubjects,
        tutorId,
        tutorName,
        token,
      );
    } catch (e) {
      if (context.mounted) {
        print('🔥 Error al iniciar tutoría instantánea: $e');
        _showStaticSnackBar(context, 'Error al cargar materias del tutor');
      }
    }
  }

  // Modal de selección de materias (idéntico al modal de Web en tutor.blade.php)
  static void _showSubjectSelectorModalStatic(
    BuildContext parentContext,
    List<Map<String, dynamic>> subjects,
    int tutorId,
    String tutorName,
    String token,
  ) {
    int? selectedSubjectId;
    String? selectedSubjectName;
    bool isSubmitting = false;
    String? modalError;

    showModalBottomSheet(
      context: parentContext,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            return Container(
              constraints: BoxConstraints(
                minHeight: MediaQuery.of(parentContext).size.height * 0.45,
                maxHeight: MediaQuery.of(parentContext).size.height * 0.82,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header del modal (igual a Web)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 20, 16, 16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 42,
                            height: 42,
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
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Tutoría al instante',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF023047),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Elige la materia y solicita al instante a $tutorName',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: isSubmitting
                                ? null
                                : () => Navigator.pop(ctx),
                            icon: const Icon(
                              Icons.close_rounded,
                              color: Color(0xFF94A3B8),
                              size: 22,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: Color(0xFFF1F5F9)),

                    // Etiqueta "Selecciona una materia"
                    const Padding(
                      padding: EdgeInsets.fromLTRB(24, 18, 24, 10),
                      child: Text(
                        'Selecciona una materia',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF334155),
                        ),
                      ),
                    ),

                    // Lista de materias del tutor
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 4),
                        itemCount: subjects.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, index) {
                          final subject = subjects[index];
                          final int subId = subject['id'] as int;
                          final String subName = subject['name'] as String;
                          final bool isSelected = selectedSubjectId == subId;

                          return InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: isSubmitting
                                ? null
                                : () {
                                    setModalState(() {
                                      selectedSubjectId = subId;
                                      selectedSubjectName = subName;
                                      modalError = null;
                                    });
                                  },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 13),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFFFFF7ED)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected
                                      ? const Color(0xFFFB8500)
                                      : const Color(0xFFE2E8F0),
                                  width: 2,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      subName,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    isSelected
                                        ? Icons.check_circle_rounded
                                        : Icons.chevron_right_rounded,
                                    color: isSelected
                                        ? const Color(0xFFFB8500)
                                        : const Color(0xFFCBD5E1),
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    // Sección de confirmación dentro del modal (igual a #instant-confirm-section en Web)
                    if (selectedSubjectId != null &&
                        selectedSubjectName != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 14, 24, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color: const Color(0xFFE2E8F0)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Materia seleccionada',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    selectedSubjectName!,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF023047),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (modalError != null) ...[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF2F2),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                      color: const Color(0xFFFECACA)),
                                ),
                                child: Text(
                                  modalError!,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFFDC2626),
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 50,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFFFB8500),
                                      Color(0xFFFF6B00),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFFFB8500)
                                          .withOpacity(0.35),
                                      blurRadius: 14,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.transparent,
                                    shadowColor: Colors.transparent,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  onPressed: isSubmitting
                                      ? null
                                      : () async {
                                          final authProvider = Provider.of<AuthProvider>(parentContext, listen: false);
                                          final userData = authProvider.userData;
                                          final bool hasAcceptedTerms = userData?['user']?['terms_accepted'] == true ||
                                              userData?['user']?['terms_accepted_at'] != null;

                                          if (!hasAcceptedTerms) {
                                             Navigator.pop(ctx);
                                             CustomToast.show(
                                               parentContext,
                                               'Debes aceptar los términos y condiciones de tutoría al instante para continuar.',
                                               isWarning: true,
                                             );
                                             return;
                                          }

                                          setModalState(() {
                                            isSubmitting = true;
                                            modalError = null;
                                          });
                                          try {
                                            final batchData =
                                                await startRadarSearch(
                                              selectedSubjectId!.toString(),
                                              token,
                                              tutorId: tutorId,
                                            );

                                            int secondsLeft = 300;
                                            if (batchData['seconds_left'] !=
                                                null) {
                                              secondsLeft = (int.tryParse(
                                                          batchData[
                                                                  'seconds_left']
                                                              .toString()) ??
                                                      300)
                                                  .clamp(1, 300);
                                            } else if (batchData[
                                                    'expires_at'] !=
                                                null) {
                                              final exp = DateTime.tryParse(
                                                  batchData['expires_at']
                                                      .toString());
                                              if (exp != null) {
                                                final diff = exp
                                                    .difference(DateTime.now())
                                                    .inSeconds;
                                                if (diff > 0) {
                                                  secondsLeft =
                                                      diff.clamp(1, 300);
                                                }
                                              }
                                            }

                                            final createdBatchId =
                                                batchData['batch_id']
                                                        ?.toString() ??
                                                    batchData['id']?.toString();

                                            final bool isAlreadyActive =
                                                batchData['already_active'] ==
                                                    true;
                                            final bool isDirectBatch =
                                                !isAlreadyActive ||
                                                    batchData[
                                                            'target_tutor_id'] !=
                                                        null;

                                            if (createdBatchId != null &&
                                                createdBatchId.isNotEmpty) {
                                              await ActiveInstantTutoringCard
                                                  .saveActiveBatchLocally(
                                                batchId: createdBatchId,
                                                subjectId: selectedSubjectId!
                                                    .toString(),
                                                subjectName:
                                                    selectedSubjectName!,
                                                secondsLeft: secondsLeft,
                                                isDirect: isDirectBatch,
                                                tutorId: isDirectBatch
                                                    ? tutorId
                                                    : null,
                                                tutorName: isDirectBatch
                                                    ? tutorName
                                                    : null,
                                              );
                                            }

                                            if (!ctx.mounted) return;
                                            Navigator.pop(ctx);

                                            if (!parentContext.mounted) return;
                                            Navigator.push(
                                              parentContext,
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    RadarSearchScreen(
                                                  subjectName:
                                                      selectedSubjectName!,
                                                  subjectId: selectedSubjectId!
                                                      .toString(),
                                                  timerSeconds: secondsLeft,
                                                  isRecovered: isAlreadyActive,
                                                  isDirect: isDirectBatch,
                                                  tutorId: isDirectBatch
                                                      ? tutorId
                                                      : null,
                                                  tutorName: isDirectBatch
                                                      ? tutorName
                                                      : null,
                                                  initialBatchId:
                                                      createdBatchId,
                                                ),
                                              ),
                                            );
                                          } catch (e) {
                                            final errMsg = e
                                                .toString()
                                                .replaceFirst(
                                                    'Exception: ', '');
                                            setModalState(() {
                                              isSubmitting = false;
                                              modalError = errMsg;
                                            });
                                          }
                                        },
                                  icon: isSubmitting
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.bolt_rounded,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                  label: Text(
                                    isSubmitting
                                        ? 'Enviando...'
                                        : 'Enviar solicitud al instante',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      const SizedBox(height: 20),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // Snackbar helper
  static void _showStaticSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFFEF4444),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

class NoGlowScrollBehavior extends ScrollBehavior {}
