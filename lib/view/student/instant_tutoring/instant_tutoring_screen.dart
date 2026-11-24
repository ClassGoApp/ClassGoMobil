import 'package:flutter_projects/api_structure/api_service.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_projects/provider/auth_provider.dart';
import 'package:flutter_projects/base_components/custom_snack_bar.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_projects/view/student/dashboard_student.dart';
import 'package:flutter_projects/styles/app_styles.dart';
import 'package:flutter_projects/view/student/instant_tutoring/widgets/radar_search_screen.dart';
import 'package:flutter_projects/view/student/instant_tutoring/widgets/student_payment_screen.dart';
import 'package:flutter_projects/view/student/instant_tutoring/widgets/tutor_model.dart';
import 'package:flutter_projects/view/student/widgets/active_instant_tutoring_card.dart';
import 'package:flutter_projects/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

class InstantTutoringScreen extends StatefulWidget {
  const InstantTutoringScreen({super.key});

  @override
  State<InstantTutoringScreen> createState() => _InstantTutoringScreenState();
}

class _InstantTutoringScreenState extends State<InstantTutoringScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounceTimer;

  bool _isLoadingData = true;
  bool _isCheckingActive = false;
  Map<String, dynamic>? _activeBatch;
  List<dynamic> _allSubjects = [];
  List<dynamic> _searchResults = [];
  Map<String, List<dynamic>> _subjectsByCategory = {};
  List<Map<String, dynamic>> _gridCategories = [];

  final List<Map<String, dynamic>> _uiCategories = [
    {'key': 'primary', 'icon': Icons.backpack_rounded, 'color': 0xFFF59E0B},
    {'key': 'secondary', 'icon': Icons.school_rounded, 'color': 0xFF3B82F6},
    {'key': 'exactSciences', 'icon': Icons.calculate_rounded, 'color': 0xFF10B981},
    {'key': 'advancedEngineering', 'icon': Icons.precision_manufacturing_rounded, 'color': 0xFFEF4444},
    {'key': 'socialAndEconomicSciences', 'icon': Icons.public_rounded, 'color': 0xFF8B5CF6},
    {'key': 'languages', 'icon': Icons.translate_rounded, 'color': 0xFFEC4899},
    {'key': 'marketingAndDigitalCommunication', 'icon': Icons.campaign_rounded, 'color': 0xFFF97316},
    {'key': 'artAndDesign', 'icon': Icons.palette_rounded, 'color': 0xFF14B8A6},
    {'key': 'gastronomyAndPastry', 'icon': Icons.restaurant_rounded, 'color': 0xFFEAB308},
    {'key': 'engineeringAndTechnology', 'icon': Icons.computer_rounded, 'color': 0xFF6366F1},
    {'key': 'psychologyAndPersonalDevelopment', 'icon': Icons.psychology_rounded, 'color': 0xFF06B6D4},
    {'key': 'sportsAndWellness', 'icon': Icons.fitness_center_rounded, 'color': 0xFF84CC16},
  ];

  final Map<String, String> _categoryKeyToApiName = {
    'primary': 'Primaria',
    'secondary': 'Secundaria',
    'exactSciences': 'Ciencias Exactas',
    'advancedEngineering': 'Ingeniería Avanzada',
    'socialAndEconomicSciences': 'Ciencias Sociales y Económicas',
    'languages': 'Idiomas',
    'marketingAndDigitalCommunication': 'Marketing y Comunicación Digital',
    'artAndDesign': 'Arte y Diseño',
    'gastronomyAndPastry': 'Gastronomía y Repostería',
    'engineeringAndTechnology': 'Ingeniería y Tecnología',
    'psychologyAndPersonalDevelopment': 'Psicología y Desarrollo Personal',
    'sportsAndWellness': 'Deporte y Bienestar',
  };

  @override
  void initState() {
    super.initState();
    _initFlow();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  Future<void> _initFlow() async {
    await _loadJsonData();
    await _checkActiveSession();

    if (_activeBatch != null && mounted) {
      if (_activeBatch!['phase'] == 'payment_pending' && _activeBatch!['booking_id'] != null) {
        final tutorName = _activeBatch!['tutor_name']?.toString() ?? 'Tutor';
        final bookingId = int.tryParse(_activeBatch!['booking_id'].toString()) ?? 0;
        final subjectName = _activeBatch!['subject_name']?.toString() ?? 'Tutoría al instante';
        final tutor = TutorResponse(
          id: int.tryParse(_activeBatch!['accepted_item_id']?.toString() ?? '') ?? 0,
          name: tutorName,
          avatarUrl: '',
          pricePerHour: '',
        );
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => StudentPaymentScreen(
              tutor: tutor,
              subjectName: subjectName,
              bookingId: bookingId,
              batchId: int.tryParse(_activeBatch!['batch_id']?.toString() ?? ''),
            ),
          ),
        ).then((_) {
          _checkActiveSession();
        });
        return;
      }

      if (_activeBatch!['phase'] == 'meet_ready') {
        // En curso: No lanzar radar de búsqueda
        return;
      }

      if (_activeBatch!['phase'] == 'searching' || _activeBatch!['phase'] == 'waiting_tutor') {
        final subjectId = _activeBatch!['subject_id'].toString();
        final savedSubName = _activeBatch!['direct_subject_name']?.toString();
        final subjectName = (savedSubName != null && savedSubName.isNotEmpty)
            ? savedSubName
            : _getSubjectNameFromId(subjectId);
        final rawSeconds = _activeBatch!['seconds_left'];
        final int secondsToPass = (rawSeconds is num) ? rawSeconds.toInt() : 300;

        _navegarAlRadar(
          subjectName,
          subjectId,
          secondsToPass,
          isRecovered: true,
          initialBatchId: _activeBatch!['batch_id']?.toString(),
          isDirect: _activeBatch!['is_direct'] == true,
          tutorId: _activeBatch!['direct_tutor_id'] as int?,
          tutorName: _activeBatch!['direct_tutor_name']?.toString(),
        );
        return;
      }
    }
  }

  Future<void> _checkActiveSession() async {
    if (!mounted) return;
    setState(() => _isCheckingActive = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';

      final result = await checkActiveBatch(token);
      if (result['active'] == true) {
        final String currentBatchId =
            (result['batch_id'] ?? result['id'] ?? '').toString();
        final String savedDirectBatchId =
            prefs.getString('active_direct_batch_id') ?? '';
        final bool isDirect = result['target_tutor_id'] != null ||
            (currentBatchId.isNotEmpty &&
                currentBatchId == savedDirectBatchId);
        if (isDirect) {
          result['is_direct'] = true;
          result['direct_tutor_id'] = result['target_tutor_id'] is int
              ? result['target_tutor_id'] as int
              : (int.tryParse(result['target_tutor_id']?.toString() ?? '') ??
                  prefs.getInt('active_direct_tutor_id'));
          result['direct_tutor_name'] = result['tutor_name']?.toString() ??
              prefs.getString('active_direct_tutor_name');
          result['direct_subject_name'] =
              prefs.getString('active_direct_subject_name');
        }
        _activeBatch = result;
      } else {
        await prefs.remove('active_direct_batch_id');
        await prefs.remove('active_direct_tutor_id');
        await prefs.remove('active_direct_tutor_name');
        await prefs.remove('active_direct_subject_name');
        _activeBatch = null;
      }
    } catch (e) {
      _activeBatch = null;
    } finally {
      if (mounted) {
        setState(() => _isCheckingActive = false);
      }
    }
  }

  String _getCategoryName(BuildContext context, String key) {
    final l10n = AppLocalizations.of(context)!;
    switch (key) {
      case 'primary': return l10n.primary;
      case 'secondary': return l10n.secondary;
      case 'exactSciences': return l10n.exactSciences;
      case 'advancedEngineering': return l10n.advancedEngineering;
      case 'socialAndEconomicSciences': return l10n.socialAndEconomicSciences;
      case 'languages': return l10n.languages;
      case 'marketingAndDigitalCommunication': return l10n.marketingAndDigitalCommunication;
      case 'artAndDesign': return l10n.artAndDesign;
      case 'gastronomyAndPastry': return l10n.gastronomyAndPastry;
      case 'engineeringAndTechnology': return l10n.engineeringAndTechnology;
      case 'psychologyAndPersonalDevelopment': return l10n.psychologyAndPersonalDevelopment;
      case 'sportsAndWellness': return l10n.sportsAndWellness;
      default: return key;
    }
  }

  String _getSubjectNameFromId(String subjectId) {
    for (var subject in _allSubjects) {
      if (subject['id_materia'].toString() == subjectId) {
        return subject['Materia'];
      }
    }
    return "Tutoría Activa";
  }

  Future<void> _confirmarYNavegarAlRadar(
      BuildContext context, String materiaName, String materiaId) async {
    final hasConflict =
        await ActiveInstantTutoringCard.checkAndShowActiveSessionModal(context);
    if (hasConflict || !context.mounted) return;

    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(l10n.confirmSearch,
              style: const TextStyle(fontWeight: FontWeight.bold)),
          content: Text(
              l10n.confirmSearchMessage(materiaName)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child:
                  Text(l10n.cancel, style: const TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E40AF),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                FocusScope.of(context).unfocus();
                Navigator.pop(context);
                _navegarAlRadar(materiaName, materiaId, 300);
              },
              child: Text(l10n.yesSearchTutor,
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _loadJsonData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';

      final jsonData = await getCategoriasMaterias(token);

      final List<dynamic> categoriasApi = jsonData['data'];
      final Map<String, List<dynamic>> grouped = {};
      final List<dynamic> allSubjectsFlat = [];

      for (var cat in categoriasApi) {
        String catName = cat['categoria'] ?? 'Sin Categoría';
        List<dynamic> materiasArray = cat['materias'] ?? [];
        List<dynamic> materiasAdaptadas = [];

        for (var mat in materiasArray) {
          var subjectAdapted = {
            'Subcategoría': catName,
            'Materia': mat['materia'],
            'id_materia': mat['id_materia']
          };
          materiasAdaptadas.add(subjectAdapted);
          allSubjectsFlat.add(subjectAdapted);
        }

        grouped[catName] = materiasAdaptadas;
      }

      _gridCategories = categoriasApi.map((cat) {
        final apiName = cat['categoria'] ?? '';

        // Encontrar la clave UI que corresponde a este nombre API
        String matchedKey = '';
        _categoryKeyToApiName.forEach((key, val) {
          if (val == apiName) {
            matchedKey = key;
          }
        });

        // Encontrar los datos UI (icon y color) usando la clave
        final matchedUi = _uiCategories.firstWhere(
          (u) => u['key'] == matchedKey,
          orElse: () => <String, dynamic>{},
        );

        return {
          'apiName': apiName,
          'key': matchedKey,
          'icon': matchedUi['icon'] ?? Icons.category_rounded,
          'color': matchedUi['color'] ?? 0xFF6366F1,
        };
      }).toList();

      if (mounted) {
        setState(() {
          _allSubjects = allSubjectsFlat;
          _subjectsByCategory = grouped;
          _isLoadingData = false;
        });
      }
    } catch (e) {
      print("🔥 Error al cargar materias: $e");
      if (mounted) setState(() => _isLoadingData = false);
    }
  }

  void _procesarToqueMateria(String materiaName, String materiaId) {
    FocusScope.of(context).unfocus();

    if (_isCheckingActive) return;

    // 1. Validar términos y condiciones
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

    if (_activeBatch != null) {
      if (_activeBatch!['phase'] == 'meet_ready') {
        final tutorName = _activeBatch!['tutor_name']?.toString() ?? 'tu tutor';
        CustomToast.show(
          context,
          'Ya tienes una tutoría activa en curso con $tutorName. Espera a que termine para solicitar otra.',
          isWarning: true,
        );
        return;
      }

      if (_activeBatch!['phase'] == 'payment_pending' && _activeBatch!['booking_id'] != null) {
        final tutorName = _activeBatch!['tutor_name']?.toString() ?? 'Tutor';
        final bookingId = int.tryParse(_activeBatch!['booking_id'].toString()) ?? 0;
        final subjectName = _activeBatch!['subject_name']?.toString() ?? 'Tutoría al instante';
        final tutor = TutorResponse(
          id: int.tryParse(_activeBatch!['accepted_item_id']?.toString() ?? '') ?? 0,
          name: tutorName,
          avatarUrl: '',
          pricePerHour: '',
        );
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => StudentPaymentScreen(
              tutor: tutor,
              subjectName: subjectName,
              bookingId: bookingId,
              batchId: int.tryParse(_activeBatch!['batch_id']?.toString() ?? ''),
            ),
          ),
        ).then((_) {
          _checkActiveSession();
        });
        return;
      }

      if (_activeBatch!['phase'] == 'searching' || _activeBatch!['phase'] == 'waiting_tutor') {
        final activeSubjectId = _activeBatch!['subject_id'].toString();
        final savedSubName = _activeBatch!['direct_subject_name']?.toString();
        final activeSubjectName =
            (savedSubName != null && savedSubName.isNotEmpty)
                ? savedSubName
                : _getSubjectNameFromId(activeSubjectId);

        final rawSeconds = _activeBatch!['seconds_left'];
        final int secondsToPass = (rawSeconds is num) ? rawSeconds.toInt() : 300;
        final String? activeBatchId = _activeBatch!['batch_id']?.toString();

        _navegarAlRadar(
          activeSubjectName,
          activeSubjectId,
          secondsToPass,
          isRecovered: true,
          initialBatchId: activeBatchId,
          isDirect: _activeBatch!['is_direct'] == true,
          tutorId: _activeBatch!['direct_tutor_id'] as int?,
          tutorName: _activeBatch!['direct_tutor_name']?.toString(),
        );
        return;
      }
    }

    _confirmarYNavegarAlRadar(context, materiaName, materiaId);
  }

  void _navegarAlRadar(
    String name,
    String id,
    int seconds, {
    bool isRecovered = false,
    String? initialBatchId,
    bool isDirect = false,
    int? tutorId,
    String? tutorName,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RadarSearchScreen(
          subjectName: name,
          subjectId: id,
          timerSeconds: seconds,
          isRecovered: isRecovered,
          isDirect: isDirect,
          tutorId: tutorId,
          tutorName: tutorName,
          initialBatchId: initialBatchId,
        ),
      ),
    ).then((_) {
      _checkActiveSession();
    });
  }

  void _onSearchChanged(String query) {
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();

    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;

      setState(() {
        if (query.trim().isEmpty) {
          _searchResults = [];
        } else {
          final lowerQuery = query.trim().toLowerCase();
          _searchResults = _allSubjects.where((subject) {
            final materia = subject['Materia']?.toString().toLowerCase() ?? '';
            return materia.contains(lowerQuery);
          }).toList();
        }
      });
    });
  }

  void _openCategoryBottomSheet(
      BuildContext context, String apiName, String uiTranslatedName, int colorHex) {
    final l10n = AppLocalizations.of(context)!;
    FocusScope.of(context).unfocus();

    final subjects = _subjectsByCategory[apiName] ?? [];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.70,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 20),
                width: 50,
                height: 5,
                decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10)),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                          color: Color(colorHex).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12)),
                      child:
                          Icon(Icons.category_rounded, color: Color(colorHex)),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Text(
                        uiTranslatedName,
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A)),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 30),

              Expanded(
                child: subjects.isEmpty
                    ? Center(
                        child: Text(l10n.connectionError,
                            style: const TextStyle(color: Colors.grey)))
                    : ListView.builder(
                        physics: const BouncingScrollPhysics(),
                        itemCount: subjects.length,
                        itemBuilder: (context, index) {
                          final subject = subjects[index];
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 24, vertical: 4),
                            title: Text(subject['Materia'],
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF334155))),
                            trailing: const Icon(
                                Icons.arrow_forward_ios_rounded,
                                size: 16,
                                color: Colors.grey),
                            onTap: () {
                              Navigator.pop(context);
                              _procesarToqueMateria(subject['Materia'],
                                  subject['id_materia'].toString());
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final bool isSearching = _searchController.text.trim().isNotEmpty;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: AppColors.backgroundLight,
        body: SafeArea(
          child: _isLoadingData
              ? const Center(
                  child: CircularProgressIndicator(color: Color(0xFF1E40AF)))
              : Stack(children: [
                  CustomScrollView(
                    physics: const ClampingScrollPhysics(),
                    slivers: [
                      SliverAppBar(
                        backgroundColor: const Color(0xFFF4F4FB),
                        pinned: true,
                        floating: false,
                        elevation: 1,
                        automaticallyImplyLeading: false,
                        title: Text(
                          l10n.instantTutor,
                          style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A)),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (_activeBatch != null && _activeBatch!['phase'] == 'meet_ready') ...[
                                Container(
                                  margin: const EdgeInsets.only(bottom: 20),
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(18),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.12),
                                        blurRadius: 16,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF10B981).withOpacity(0.2),
                                              borderRadius: BorderRadius.circular(20),
                                            ),
                                            child: const Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.circle, color: Color(0xFF10B981), size: 8),
                                                SizedBox(width: 6),
                                                Text(
                                                  'CLASE EN CURSO',
                                                  style: TextStyle(
                                                    color: Color(0xFF10B981),
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.bold,
                                                    letterSpacing: 0.5,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        'Tienes una tutoría activa con ${_activeBatch!['tutor_name'] ?? 'tu tutor'}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Materia: ${_activeBatch!['subject_name'] ?? 'Tutoría al instante'}',
                                        style: const TextStyle(
                                          color: Color(0xFF94A3B8),
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      Row(
                                        children: [
                                          if (_activeBatch!['meeting_link'] != null && _activeBatch!['meeting_link'].toString().isNotEmpty)
                                            Expanded(
                                              child: ElevatedButton.icon(
                                                onPressed: () async {
                                                  final url = Uri.parse(_activeBatch!['meeting_link'].toString());
                                                  if (await canLaunchUrl(url)) {
                                                    await launchUrl(url, mode: LaunchMode.externalApplication);
                                                  }
                                                },
                                                icon: const Icon(Icons.videocam_rounded, size: 18, color: Colors.white),
                                                label: const Text('Entrar a Clase', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: const Color(0xFF0284C7),
                                                  foregroundColor: Colors.white,
                                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                                ),
                                              ),
                                            ),
                                          const SizedBox(width: 10),
                                          OutlinedButton(
                                            onPressed: () {
                                              DashboardStudent.goToHomeAndRefresh();
                                            },
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor: Colors.white,
                                              side: const BorderSide(color: Color(0xFF475569)),
                                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                                            ),
                                            child: const Text('Inicio', style: TextStyle(fontSize: 13)),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              Text(
                                l10n.whatSubjectNeedHelp,
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium!
                                    .copyWith(
                                      fontWeight: FontWeight.w800,
                                      fontFamily: 'outfit',
                                      color: const Color(0xFF0F172A),
                                      height: 1.1,
                                    ),
                              ),
                              const SizedBox(height: 20),
                              Container(
                                height: 56,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                        color: Colors.black.withOpacity(0.04),
                                        blurRadius: 15,
                                        offset: const Offset(0, 5)),
                                  ],
                                ),
                                child: TextField(
                                  controller: _searchController,
                                  onChanged: _onSearchChanged,
                                  autofocus: false,
                                  decoration: InputDecoration(
                                    hintText: l10n.searchSubjectPlaceholder,
                                    hintStyle:
                                        TextStyle(color: Colors.grey.shade400),
                                    prefixIcon: const Icon(Icons.search_rounded,
                                        color: Color(0xFF1E40AF)),
                                    suffixIcon: isSearching
                                        ? IconButton(
                                            icon: const Icon(Icons.clear,
                                                color: Colors.grey, size: 20),
                                            onPressed: () {
                                              _searchController.clear();
                                              _onSearchChanged('');
                                              FocusScope.of(context).unfocus();
                                            },
                                          )
                                        : null,
                                    border: InputBorder.none,
                                    contentPadding:
                                        const EdgeInsets.symmetric(vertical: 18),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
      
                      if (isSearching) ...[
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.only(
                                left: 24, bottom: 10, top: 10),
                            child: Text(
                              l10n.searchResults(_searchResults.length),
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey),
                            ),
                          ),
                        ),
                        _searchResults.isEmpty
                            ? SliverToBoxAdapter(
                                child: Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(40.0),
                                    child: Text(l10n.noSubjectsFound,
                                        style: const TextStyle(color: Colors.grey)),
                                  ),
                                ),
                              )
                            : SliverList(
                                delegate: SliverChildBuilderDelegate(
                                  (context, index) {
                                    final subject = _searchResults[index];
                                    return ListTile(
                                      contentPadding: const EdgeInsets.symmetric(
                                          horizontal: 24, vertical: 2),
                                      title: Text(subject['Materia'],
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFF334155))),
                                      subtitle: Text(subject['Subcategoría'],
                                          style: TextStyle(
                                              color: Colors.grey.shade500,
                                              fontSize: 12)),
                                      trailing: const Icon(
                                          Icons.arrow_forward_ios_rounded,
                                          size: 16,
                                          color: Colors.grey),
                                      onTap: () {
                                        FocusScope.of(context).unfocus();
                                        _procesarToqueMateria(subject['Materia'],
                                            subject['id_materia'].toString());
                                      },
                                    );
                                  },
                                  childCount: _searchResults.length,
                                ),
                              ),
                      ] else ...[
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 10),
                            child: Text(
                              l10n.exploreCategoriesTitle,
                              style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A)),
                            ),
                          ),
                        ),
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          sliver: SliverGrid(
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              mainAxisSpacing: 15,
                              crossAxisSpacing: 15,
                              childAspectRatio: 1.15,
                            ),
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                final cat = _gridCategories[index];
      
                                final catKey = cat['key'] as String;
                                final apiName = cat['apiName'] as String;
                                final color = cat['color'] as int;
                                final icon = cat['icon'] as IconData;
      
                                final translatedName = _getCategoryName(context, catKey);
      
                                return GestureDetector(
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    _openCategoryBottomSheet(
                                        context, apiName, translatedName, color);
                                  },
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(24),
                                      boxShadow: [
                                        BoxShadow(
                                            color: Colors.black.withOpacity(0.03),
                                            blurRadius: 10,
                                            offset: const Offset(0, 4)),
                                      ],
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(16.0),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(10),
                                            decoration: BoxDecoration(
                                              color: Color(color)
                                                  .withOpacity(0.1),
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                            ),
                                            child: Icon(icon,
                                                color: Color(color),
                                                size: 26),
                                          ),
                                          Text(
                                            translatedName,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontFamily: 'manrope',
                                                fontSize: 14,
                                                color: Color(0xFF0F172A),
                                                height: 1.2),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                              childCount: _gridCategories.length,
                            ),
                          ),
                        ),
                      ],
                      const SliverToBoxAdapter(
                          child: SizedBox(height: 100)),
                    ],
                  ),
                  if (_isCheckingActive)
                    const Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: LinearProgressIndicator(
                          color: Color(0xFF1E40AF), minHeight: 3),
                    ),
                ]),
        ),
      ),
    );
  }
}
