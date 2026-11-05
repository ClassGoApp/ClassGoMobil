import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_projects/api_structure/api_service.dart';
import 'package:flutter_projects/helpers/slide_up_route.dart';
import 'package:flutter_projects/l10n/app_localizations.dart';
import 'package:flutter_projects/provider/auth_provider.dart';
import 'package:flutter_projects/services/subject_translation_service.dart';
import 'package:flutter_projects/styles/app_styles.dart';
import 'package:flutter_projects/view/student/reservations/tutor_reservation_screen.dart';
import 'package:flutter_projects/view/student/services/text_normalization.dart';
import 'package:provider/provider.dart';
import '../services/tutors_formatter_service.dart';

class NewReservationModal extends StatefulWidget {
  const NewReservationModal({Key? key}) : super(key: key);

  @override
  State<NewReservationModal> createState() => _NewReservationModalState();
}

class _NewReservationModalState extends State<NewReservationModal> {
  final List<Map<String, dynamic>> _institutions = [
    {'label': 'Colegio', 'icon': Icons.menu_book_rounded},
    {'label': 'Universidad', 'icon': Icons.school_rounded},
    {'label': 'Instituto', 'icon': Icons.account_balance_rounded},
  ];

  String? _selectedInstitution;
  List<Map<String, dynamic>> _subjects = [];
  List<Map<String, dynamic>> _filteredSubjects = [];
  Map<String, dynamic>? _selectedSubject;
  final TextEditingController _subjectFilterController =
      TextEditingController();
  List<Map<String, dynamic>> _tutors = [];
  bool _loadingTutors = false;
  bool _loading = false;
  VoidCallback? _modalFilterListener;

  @override
  void initState() {
    super.initState();
    _subjectFilterController.addListener(_onSubjectFilterChanged);
  }

  @override
  void dispose() {
    _subjectFilterController.removeListener(_onSubjectFilterChanged);
    _subjectFilterController.dispose();
    super.dispose();
  }

  void _onSubjectFilterChanged() {
    _filterSubjects(_subjectFilterController.text);
  }

  int? _extractSubjectIdInt(dynamic s) {
    if (s is Map) {
      for (final k in [
        'id',
        'subject_id',
        'id_subget',
        'id_subjet',
        'subget_id'
      ]) {
        if (s[k] != null) {
          final parsed = int.tryParse(s[k].toString());
          if (parsed != null) return parsed;
        }
      }
    }
    return null;
  }

  Future<void> _loadSubjectsForInstitution(String institution) async {
    setState(() {
      _loading = true;
      _subjects = [];
      _filteredSubjects = [];
      _selectedSubject = null;
      _tutors = [];
    });
    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final token = auth.token;
      final respInst = await getSubjectsForInstitution(token, institution);
      List<dynamic> instData = [];

      if (respInst.containsKey('data')) {
        instData = respInst['data'] ?? [];
      } else if (respInst.containsKey('subjects')) {
        instData = respInst['subjects'] ?? [];
      }

      final parsed = instData
          .map<Map<String, dynamic>>((e) =>
              e is Map ? Map<String, dynamic>.from(e) : {'name': e.toString()})
          .toList();

      if (mounted) {
        setState(() {
          _subjects = parsed;
          _filteredSubjects = List<Map<String, dynamic>>.from(parsed);
          _subjectFilterController.text = '';
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _subjects = [];
          _filteredSubjects = [];
          _loading = false;
        });
      }
    }
  }

  void _filterSubjects(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      setState(() {
        _filteredSubjects = List<Map<String, dynamic>>.from(_subjects);
      });
      return;
    }
    setState(() {
      _filteredSubjects = _subjects.where((s) {
        final raw = (s['name'] ?? s['title'] ?? s['subject'] ?? '').toString();
        final name = normalize(raw);
        if (name.contains(normalize(q))) return true;
        return SubjectTranslationService.matchesKeyword(s, q);
      }).toList();
      if (_selectedSubject != null &&
          !_filteredSubjects.contains(_selectedSubject)) {
        _selectedSubject = null;
      }
    });
  }

  Future<void> _loadTutorsForSubject(
      String keyword, Map<String, dynamic>? subjectMap) async {
    setState(() {
      _loadingTutors = true;
      _tutors = [];
    });
    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final token = auth.token;
      final int? subjId = _extractSubjectIdInt(subjectMap);
      final parsed = await fetchTutorsSimple(
        token,
        keyword,
        subjectId: subjId,
      );
      if (mounted) {
        setState(() {
          _tutors = parsed;
          _loadingTutors = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _tutors = [];
          _loadingTutors = false;
        });
      }
    }
  }

  Future<void> _showSubjectsPicker(AppLocalizations l10n) async {
    _filterSubjects(_subjectFilterController.text);
    _modalFilterListener = null;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final isDark = theme.brightness == Brightness.dark;
        return DraggableScrollableSheet(
          initialChildSize: 0.65,
          minChildSize: 0.45,
          maxChildSize: 0.92,
          expand: false,
          builder: (context, scrollController) {
            return StatefulBuilder(builder: (context, sheetSetState) {
              if (_modalFilterListener == null) {
                _modalFilterListener = () {
                  _filterSubjects(_subjectFilterController.text);
                  try {
                    sheetSetState(() {});
                  } catch (_) {}
                };
                _subjectFilterController.addListener(_modalFilterListener!);
              }

              return Container(
                decoration: BoxDecoration(
                  color: isDark ? theme.cardColor : Colors.white,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: Column(
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: Colors.grey.withOpacity(0.35),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          l10n.selectMatterHint,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: isDark ? Colors.white : AppColors.darkBlue,
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close_rounded, size: 22),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _subjectFilterController,
                      decoration: InputDecoration(
                        hintText: 'Buscar materia...',
                        prefixIcon: const Icon(Icons.search_rounded,
                            color: AppColors.primaryGreen),
                        filled: true,
                        fillColor: isDark
                            ? Colors.white.withOpacity(0.06)
                            : const Color(0xFFF1F5F9),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                        suffixIcon: _subjectFilterController.text.isNotEmpty
                            ? GestureDetector(
                                onTap: () {
                                  _subjectFilterController.clear();
                                  _filterSubjects('');
                                  try {
                                    sheetSetState(() {});
                                  } catch (_) {}
                                },
                                child: const Icon(Icons.clear_rounded),
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: Builder(builder: (context) {
                        final items =
                            List<Map<String, dynamic>>.from(_filteredSubjects);
                        if (items.isEmpty) {
                          return Center(
                            child: Text(
                              l10n.noSubjects,
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 14,
                              ),
                            ),
                          );
                        }
                        return ListView.separated(
                          controller: scrollController,
                          itemCount: items.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 6),
                          itemBuilder: (context, index) {
                            if (index < 0 || index >= items.length) {
                              return const SizedBox.shrink();
                            }
                            final s = items[index];
                            final name =
                                SubjectTranslationService.getTranslation(
                                    s, context);
                            final rawName = s['name']?.toString() ??
                                s['title']?.toString() ??
                                s['subject']?.toString() ??
                                'Materia';
                            final displayName =
                                name.isNotEmpty ? name : rawName;
                            final isSelected = _selectedSubject != null &&
                                (_selectedSubject == s ||
                                    (_extractSubjectIdInt(_selectedSubject) !=
                                            null &&
                                        _extractSubjectIdInt(
                                                _selectedSubject) ==
                                            _extractSubjectIdInt(s)));

                            return InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () {
                                setState(() {
                                  _selectedSubject = s;
                                });
                                Navigator.of(context).pop();
                                _loadTutorsForSubject(rawName, s);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 13),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppColors.primaryGreen.withOpacity(0.1)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isSelected
                                        ? AppColors.primaryGreen
                                        : Colors.grey.withOpacity(0.18),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        displayName,
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: isSelected
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: isDark
                                              ? Colors.white
                                              : const Color(0xFF1E293B),
                                        ),
                                      ),
                                    ),
                                    Icon(
                                      isSelected
                                          ? Icons.check_circle_rounded
                                          : Icons.chevron_right_rounded,
                                      size: 20,
                                      color: isSelected
                                          ? AppColors.primaryGreen
                                          : Colors.grey.shade400,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      }),
                    ),
                  ],
                ),
              );
            });
          },
        );
      },
    );

    if (_modalFilterListener != null) {
      try {
        _subjectFilterController.removeListener(_modalFilterListener!);
      } catch (_) {}
      _modalFilterListener = null;
    }
  }

  void _openTutorProfile(Map<String, dynamic> t) {
    final raw = t['raw'] as Map<String, dynamic>?;
    final profile = raw != null && raw['profile'] is Map
        ? Map<String, dynamic>.from(raw['profile'])
        : <String, dynamic>{};

    final String tutorId = (t['id'] ??
            (raw != null ? raw['id'] : null) ??
            profile['user_id'] ??
            profile['id'] ??
            '')
        .toString();

    final String tutorName =
        (t['name'] ?? profile['full_name'] ?? profile['name'] ?? 'Tutor')
            .toString();

    final String tutorImage = (t['avatar']?.toString().isNotEmpty == true)
        ? t['avatar'].toString()
        : resolveTutorAvatarUrl(profile['image']?.toString());

    final String tutorVideo =
        (t['intro_video'] ?? profile['intro_video'] ?? '').toString();

    final String description = (t['description'] ??
            profile['description'] ??
            'No hay descripción disponible.')
        .toString();

    final double ratingVal = t['rating'] is num
        ? (t['rating'] as num).toDouble()
        : (raw != null && raw['avg_rating'] != null
            ? (raw['avg_rating'] is num
                ? (raw['avg_rating'] as num).toDouble()
                : double.tryParse(raw['avg_rating'].toString()) ?? 0.0)
            : 0.0);

    final double? priceVal = t['price'] is num
        ? (t['price'] as num).toDouble()
        : parseTutorPrice(profile['price'] ?? raw?['price']);

    final List<Map<String, dynamic>> reviewsList =
        (t['reviews'] is List<Map<String, dynamic>>)
            ? (t['reviews'] as List<Map<String, dynamic>>)
            : <Map<String, dynamic>>[];

    final subjectsList = <Map<String, dynamic>>[];
    String? extractId(dynamic s) {
      if (s is Map) {
        for (final k in [
          'id',
          'subject_id',
          'id_subget',
          'id_subjet',
          'subget_id'
        ]) {
          if (s[k] != null) return s[k].toString();
        }
      }
      return null;
    }

    final dynamic rawSubjects = (raw != null && raw['subjects'] is List)
        ? raw['subjects']
        : (profile['subjects'] is List ? profile['subjects'] : null);

    if (rawSubjects is List) {
      for (final s in rawSubjects) {
        if (s is Map && s['name'] != null) {
          final subjectMap = Map<String, dynamic>.from(s);
          subjectMap['id'] ??= extractId(s);
          subjectsList.add(subjectMap);
        } else if (s is String) {
          subjectsList.add({'id': null, 'name': s});
        }
      }
    }

    final int completedCourses = t['completed_courses'] is int
        ? t['completed_courses'] as int
        : (raw != null && raw['completed_courses_count'] != null
            ? (int.tryParse(raw['completed_courses_count'].toString()) ?? 0)
            : 0);

    Navigator.push(
      context,
      SlideUpRoute(
        page: ReservationTutorProfileScreen(
          tutorId: tutorId,
          tutorName: tutorName,
          tutorImage: tutorImage.isNotEmpty
              ? tutorImage
              : AppImages.placeHolderImage,
          tutorVideo: tutorVideo,
          description: description,
          rating: ratingVal,
          subjects: subjectsList,
          completedCourses: completedCourses,
          tagline: (t['tagline'] ?? profile['tagline'] ?? '').toString(),
          price: priceVal,
          reviews: reviewsList,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final String selectedSubjectLabel = _selectedSubject != null
        ? (SubjectTranslationService.getTranslation(
                    _selectedSubject!, context)
                .isNotEmpty
            ? SubjectTranslationService.getTranslation(
                _selectedSubject!, context)
            : (_selectedSubject!['name'] ??
                    _selectedSubject!['title'] ??
                    _selectedSubject!['subject'])
                .toString())
        : l10n.selectMatterHint;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Barra superior (handle)
            Center(
              child: Container(
                width: 42,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.35),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),

            // Header limpio y acorde a la app
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primaryGreen.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.event_available_rounded,
                    color: AppColors.primaryGreen,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.createNewReservationModal,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: isDark ? Colors.white : AppColors.darkBlue,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.selectInstitutionTypeHint,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: isDark
                              ? Colors.white70
                              : const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(
                    Icons.close_rounded,
                    color: isDark ? Colors.white70 : const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Selector de institución (3 tarjetas limpias en fila)
            Row(
              children: _institutions.map((inst) {
                final String label = inst['label'] as String;
                final IconData icon = inst['icon'] as IconData;
                final bool isSelected = _selectedInstitution == label;

                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: label != _institutions.last['label'] ? 8.0 : 0,
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        if (_selectedInstitution == label) return;
                        setState(() {
                          _selectedInstitution = label;
                        });
                        _loadSubjectsForInstitution(label);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(
                            vertical: 12, horizontal: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primaryGreen
                              : (isDark
                                  ? Colors.white.withOpacity(0.05)
                                  : const Color(0xFFF8FAFC)),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primaryGreen
                                : (isDark
                                    ? Colors.white12
                                    : const Color(0xFFE2E8F0)),
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              icon,
                              size: 22,
                              color: isSelected
                                  ? Colors.white
                                  : AppColors.primaryGreen,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? Colors.white
                                    : (isDark
                                        ? Colors.white
                                        : const Color(0xFF334155)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // Selector de materia
            if (_loading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 14.0),
                  child: CircularProgressIndicator(
                    color: AppColors.primaryGreen,
                    strokeWidth: 2.5,
                  ),
                ),
              )
            else
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: _subjects.isNotEmpty
                    ? () => _showSubjectsPicker(l10n)
                    : null,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withOpacity(0.05)
                        : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _selectedSubject != null
                          ? AppColors.primaryGreen.withOpacity(0.6)
                          : (isDark
                              ? Colors.white12
                              : const Color(0xFFE2E8F0)),
                      width: 1.4,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.auto_stories_outlined,
                        size: 20,
                        color: _selectedSubject != null
                            ? AppColors.primaryGreen
                            : Colors.grey.shade500,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          selectedSubjectLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: _selectedSubject != null
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: _selectedSubject != null
                                ? (isDark
                                    ? Colors.white
                                    : const Color(0xFF0F172A))
                                : Colors.grey.shade500,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: _subjects.isNotEmpty
                            ? AppColors.primaryGreen
                            : Colors.grey.shade400,
                      ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 14),

            // Lista de tutores disponibles para la materia seleccionada
            if (_loadingTutors)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 20.0),
                  child: CircularProgressIndicator(
                    color: AppColors.orangeprimary,
                    strokeWidth: 2.5,
                  ),
                ),
              )
            else if (_selectedSubject != null && _tutors.isEmpty)
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withOpacity(0.04)
                      : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    Icon(Icons.person_search_rounded,
                        size: 32, color: Colors.grey.shade400),
                    const SizedBox(height: 6),
                    Text(
                      'No se encontraron tutores para esta materia',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              )
            else if (_tutors.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Text(
                  'Tutores disponibles (${_tutors.length})',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white70 : const Color(0xFF475569),
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.36,
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _tutors.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final t = _tutors[index];
                    final String name =
                        t['name']?.toString() ?? 'Tutor';
                    final String subtitle =
                        t['title']?.toString() ?? '';
                    final String avatarUrl =
                        t['avatar']?.toString() ?? '';
                    final double rating = t['rating'] is num
                        ? (t['rating'] as num).toDouble()
                        : 0.0;
                    final double? price = t['price'] as double?;

                    return InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => _openTutorProfile(t),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white.withOpacity(0.05)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isDark
                                ? Colors.white12
                                : const Color(0xFFE2E8F0),
                          ),
                          boxShadow: isDark
                              ? null
                              : [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.03),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                        ),
                        child: Row(
                          children: [
                            // Avatar con foto real del tutor
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color:
                                      AppColors.primaryGreen.withOpacity(0.3),
                                  width: 2,
                                ),
                              ),
                              child: ClipOval(
                                child: avatarUrl.startsWith('http')
                                    ? CachedNetworkImage(
                                        imageUrl: avatarUrl,
                                        fit: BoxFit.cover,
                                        placeholder: (_, __) => Container(
                                          color: Colors.grey.withOpacity(0.1),
                                          child: const Center(
                                            child: SizedBox(
                                              width: 18,
                                              height: 18,
                                              child:
                                                  CircularProgressIndicator(
                                                      strokeWidth: 2),
                                            ),
                                          ),
                                        ),
                                        errorWidget: (_, __, ___) =>
                                            Image.asset(
                                          AppImages.placeHolderImage,
                                          fit: BoxFit.cover,
                                        ),
                                      )
                                    : Image.asset(
                                        AppImages.placeHolderImage,
                                        fit: BoxFit.cover,
                                      ),
                              ),
                            ),
                            const SizedBox(width: 12),

                            // Información del tutor
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: isDark
                                                ? Colors.white
                                                : const Color(0xFF0F172A),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(
                                        Icons.verified_rounded,
                                        color: AppColors.lightBlueColor,
                                        size: 16,
                                      ),
                                    ],
                                  ),
                                  if (subtitle.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      subtitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: isDark
                                            ? Colors.white60
                                            : const Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.star_rounded,
                                        color: AppColors.starYellow,
                                        size: 15,
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        rating.toStringAsFixed(1),
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: isDark
                                              ? Colors.white70
                                              : const Color(0xFF334155),
                                        ),
                                      ),
                                      if (price != null) ...[
                                        const SizedBox(width: 10),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: AppColors.orangeprimary
                                                .withOpacity(0.12),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            'Bs ${price.toStringAsFixed(0)}',
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.orangeprimary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color:
                                    AppColors.primaryGreen.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.arrow_forward_ios_rounded,
                                size: 14,
                                color: AppColors.primaryGreen,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],

            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  side: BorderSide(
                    color: isDark ? Colors.white24 : const Color(0xFFCBD5E1),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  l10n.cancel,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white70 : const Color(0xFF475569),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
