import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_projects/api_structure/api_service.dart';
import 'package:flutter_projects/api_structure/api_service.dart' as api_service;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_projects/api_structure/config/app_config.dart';
import 'package:flutter_projects/view/tutor/certificate/certificate_detail.dart';
import 'package:flutter_projects/view/tutor/experience/experience_detail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_projects/view/tutor/education/education_details.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_projects/services/notification_topic_service.dart';
import 'package:flutter_projects/services/google_calendar_service.dart';
import 'package:flutter_projects/services/session_guard.dart';

class AuthProvider with ChangeNotifier {
  String? _token;
  Map<String, dynamic>? _userData;
  List<Education> _educationList = [];
  List<Experience> _experienceList = [];
  List<Certificate> _certificateList = [];
  List<int> favoriteTutorIds = [];

  String? _firstName;
  String? _lastName;
  String? _email;
  String? _phone;
  String? _country;
  String? _state;
  String? _city;
  String? _zipCode;
  String? _description;
  String? _company;
  String? _identityVerificationStatus;
  bool _isLoading = true;
  bool _isSessionLoaded =
      false; // Nuevo: indica si la sesión se cargó completamente

  // Google Calendar (el estado real vive en el backend)
  bool _calendarConnected = false;
  bool _calendarNeedsReconnect = false;
  String? _calendarEmail;
  String? _calendarId;
  DateTime? _calendarStatusFetchedAt;
  StreamSubscription<String>? _fcmTokenRefreshSub;

  String? get firstName => _firstName;
  String? get lastName => _lastName;
  String? get email => _email;
  String? get phone => _phone;
  String? get country => _country;
  String? get state => _state;
  String? get city => _city;
  String? get zipCode => _zipCode;
  String? get description => _description;
  String? get company => _company;
  String? get identityVerificationStatus => _identityVerificationStatus;

  String? get token => _token;
  Map<String, dynamic>? get userData => _userData;

  bool get calendarConnected => _calendarConnected;
  bool get calendarNeedsReconnect => _calendarNeedsReconnect;
  String? get calendarEmail => _calendarEmail;
  String? get calendarId => _calendarId;
  List<Education> get educationList => _educationList;
  List<Experience> get experienceList => _experienceList;
  List<Certificate> get certificateList => _certificateList;
  bool get isLoading => _isLoading;
  bool get isSessionLoaded => _isSessionLoaded; // Nuevo getter

  bool get isLoggedIn =>
      _token != null &&
      _isSessionLoaded; // Modificado: requiere que la sesión esté cargada

  /// Obtiene el rol del usuario
  String? get userRole {
    if (_userData != null &&
        _userData!.containsKey('user') &&
        _userData!['user'].containsKey('role')) {
      String? role = _userData!['user']['role'];
      print('DEBUG - userRole detectado: $role');
      return role;
    }
    print('DEBUG - userRole no encontrado. userData: $_userData');
    return null;
  }

  /// Verifica si el usuario es un tutor
  bool get isTutor {
    bool result = userRole == 'tutor';
    print('DEBUG - isTutor: $result (userRole: ${userRole})');
    return result;
  }

  /// Verifica si el usuario es un estudiante
  bool get isStudent {
    bool result = userRole == 'student';
    print('DEBUG - isStudent: $result (userRole: ${userRole})');
    return result;
  }

  bool get isTutorVerified {
    final profile = _userData?['user']?['profile'];

    if (profile == null) return false;

    return profile['verified'] == true;
  }

  int? get userId {
    if (_userData != null &&
        _userData!.containsKey('user') &&
        _userData!['user'].containsKey('id')) {
      return _userData!['user']['id'];
    }
    return null;
  }

  /// Obtiene el nombre completo del usuario
  String get userName {
    print('DEBUG - userName llamado');
    print('DEBUG - userData: $_userData');

    if (_userData != null && _userData!.containsKey('user')) {
      final user = _userData!['user'];
      print('DEBUG - user keys: ${user.keys}');
      print('DEBUG - user data: $user');

      // Verificar si existe profile
      if (user['profile'] != null) {
        final profile = user['profile'];
        print('DEBUG - profile keys: ${profile.keys}');
        print('DEBUG - profile data: $profile');

        // Intentar obtener full_name primero
        if (profile['full_name'] != null) {
          print('DEBUG - Usando full_name: ${profile['full_name']}');
          return profile['full_name'];
        }

        // Intentar obtener first_name y last_name
        if (profile['first_name'] != null && profile['last_name'] != null) {
          final name = '${profile['first_name']} ${profile['last_name']}';
          print('DEBUG - Usando first_name + last_name: $name');
          return name;
        } else if (profile['first_name'] != null) {
          print('DEBUG - Usando solo first_name: ${profile['first_name']}');
          return profile['first_name'];
        } else if (profile['last_name'] != null) {
          print('DEBUG - Usando solo last_name: ${profile['last_name']}');
          return profile['last_name'];
        }
      }

      // Fallback: buscar en user directamente
      if (user['first_name'] != null && user['last_name'] != null) {
        final name = '${user['first_name']} ${user['last_name']}';
        print('DEBUG - Usando first_name + last_name del user: $name');
        return name;
      } else if (user['first_name'] != null) {
        print('DEBUG - Usando solo first_name del user: ${user['first_name']}');
        return user['first_name'];
      } else if (user['last_name'] != null) {
        print('DEBUG - Usando solo last_name del user: ${user['last_name']}');
        return user['last_name'];
      } else if (user['name'] != null) {
        print('DEBUG - Usando name del user: ${user['name']}');
        return user['name'];
      }
    }
    print('DEBUG - No se encontró nombre, usando "Usuario"');
    return 'Usuario';
  }

  AuthProvider() {
    _loadSession();
    loadFromPreferences();
    _initializeToken();
  }

  void updateBalance(double newBalance) {
    if (userData != null && userData!['user'] != null) {
      userData!['user']['balance'] = newBalance;
      notifyListeners();
    }
  }

  Future<void> _initializeToken() async {
    _token = _token;
    notifyListeners();
  }

  Future<void> _loadSession() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('token');
    print('DEBUG - Token cargado: ${_token != null ? "SÍ" : "NO"}');

    final userDataString = prefs.getString('userData');
    if (userDataString != null) {
      _userData = jsonDecode(userDataString) as Map<String, dynamic>;
      print('DEBUG - userData cargado: ${_userData != null ? "SÍ" : "NO"}');
      if (_userData != null) {
        print('DEBUG - userData keys: ${_userData!.keys}');
        if (_userData!.containsKey('user')) {
          print('DEBUG - user keys: ${_userData!['user'].keys}');
        }

        final role = userRole;
        if (role != null) {
          NotificationTopicService.configureTopics(role).then((_) {
            print(
                'DEBUG - Topics FCM resincronizados al cargar sesión para rol: $role');
          }).catchError((e) {
            print(
                'DEBUG - Error al resincronizar topics FCM al cargar sesión: $e');
          });
        }

        // Resincronizar token FCM + validar en segundo plano que la sesión siga activa (solo cierra ante 401 real)
        if (_token != null && _token!.isNotEmpty) {
          _syncFcmToken();
          unawaited(SessionGuard.verifySessionInBackground(_token!));
        }
      }
    } else {
      print('DEBUG - No se encontró userData en SharedPreferences');
    }

    _identityVerificationStatus = prefs.getString('identityVerificationStatus');

    // Estado de Google Calendar cacheado (se revalida contra el backend)
    _calendarConnected = prefs.getBool('calendarConnected') ?? false;
    _calendarNeedsReconnect = prefs.getBool('calendarNeedsReconnect') ?? false;
    _calendarEmail = prefs.getString('calendarEmail');
    _calendarId = prefs.getString('calendarId');

    final educationListString = prefs.getString('educationList');
    if (educationListString != null) {
      final List<dynamic> educationData = jsonDecode(educationListString);
      _educationList = educationData
          .map((item) => Education.fromJson(jsonDecode(item)))
          .toList();
    } else {
      _educationList = [];
    }

    final experienceListString = prefs.getString('experienceList');
    if (experienceListString != null) {
      final List<dynamic> experienceData = jsonDecode(experienceListString);
      _experienceList = experienceData
          .map((item) => Experience.fromJson(jsonDecode(item)))
          .toList();
    } else {
      _experienceList = [];
    }

    // Marcar que la sesión se cargó completamente
    _isSessionLoaded = true;
    _isLoading = false;
    print(
        'DEBUG - Sesión cargada. isLoggedIn: $isLoggedIn, isTutor: $isTutor, isStudent: $isStudent');
    notifyListeners();
  }

  /// Consulta al backend el estado real de Google Calendar y actualiza el
  /// estado local. Devuelve `true` si quedó conectado.
  Future<bool> refreshCalendarStatus({bool force = false}) async {
    if (_token == null) return false;

    // Evita ráfagas de peticiones (varios widgets montados a la vez).
    final last = _calendarStatusFetchedAt;
    if (!force &&
        last != null &&
        DateTime.now().difference(last) < const Duration(seconds: 5)) {
      return _calendarConnected;
    }

    final connection =
        await GoogleCalendarService.instance.fetchStatus(_token!);

    // Si el backend no respondió, conservamos el último estado conocido.
    if (connection == null) return _calendarConnected;

    _calendarStatusFetchedAt = DateTime.now();
    _applyCalendarConnection(connection);

    return _calendarConnected;
  }

  /// Desconecta Google Calendar en el backend y limpia el estado local.
  Future<bool> disconnectGoogleCalendar() async {
    if (_token == null) return false;

    final ok = await GoogleCalendarService.instance.disconnect(_token!);
    if (!ok) return false;

    _applyCalendarConnection(GoogleCalendarConnection.disconnected);
    return true;
  }

  void _applyCalendarConnection(GoogleCalendarConnection connection) {
    _calendarConnected = connection.connected;
    _calendarNeedsReconnect = connection.needsReconnect;
    _calendarId = connection.calendarId;
    _calendarEmail = connection.displayName;

    _persistCalendarState();
    notifyListeners();
  }

  Future<void> _persistCalendarState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('calendarConnected', _calendarConnected);
      await prefs.setBool('calendarNeedsReconnect', _calendarNeedsReconnect);
      if (_calendarEmail != null) {
        await prefs.setString('calendarEmail', _calendarEmail!);
      } else {
        await prefs.remove('calendarEmail');
      }
      if (_calendarId != null) {
        await prefs.setString('calendarId', _calendarId!);
      } else {
        await prefs.remove('calendarId');
      }
    } catch (e) {
      print('ERROR - No se pudo guardar el estado de Google Calendar: $e');
    }
  }

  Future<void> saveEducation(Education education) async {
    int index = _educationList.indexWhere((edu) => edu.id == education.id);
    if (index >= 0) {
      _educationList[index] = education;
    } else {
      _educationList.add(education);
    }

    SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<String> educationJsonList =
        _educationList.map((edu) => jsonEncode(edu.toJson())).toList();
    await prefs.setString('educationList', jsonEncode(educationJsonList));

    notifyListeners();
  }

  void updateEducation(int index, Education updatedEducation) async {
    if (index >= 0 && index < _educationList.length) {
      _educationList[index] = updatedEducation;

      SharedPreferences prefs = await SharedPreferences.getInstance();
      final List<String> educationJsonList =
          _educationList.map((edu) => jsonEncode(edu.toJson())).toList();
      await prefs.setString('educationList', jsonEncode(educationJsonList));

      notifyListeners();
    }
  }

  Future<void> removeEducation(int index) async {
    if (index >= 0 && index < _educationList.length) {
      _educationList.removeAt(index);

      SharedPreferences prefs = await SharedPreferences.getInstance();
      final List<String> educationJsonList =
          _educationList.map((edu) => jsonEncode(edu.toJson())).toList();
      await prefs.setString('educationList', jsonEncode(educationJsonList));

      notifyListeners();
    }
  }

  Future<void> _saveExperienceToPreferences() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();

    final List<String> experienceJsonList =
        _experienceList.map((exp) => jsonEncode(exp.toJson())).toList();

    await prefs.setString('experienceList', jsonEncode(experienceJsonList));
  }

  Future<void> loadExperiences() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();

    String? experienceJson = prefs.getString('experienceList');

    if (experienceJson != null) {
      List<dynamic> decoded = jsonDecode(experienceJson);

      _experienceList =
          decoded.map((exp) => Experience.fromJson(jsonDecode(exp))).toList();

      notifyListeners();
    }
  }

  Future<void> removeExperience(int index) async {
    if (index >= 0 && index < _experienceList.length) {
      _experienceList.removeAt(index);
      await _saveExperienceToPreferences();
      notifyListeners();
    } else {}
  }

  Future<void> saveExperience(Experience newExperience) async {
    _experienceList.add(newExperience);
    await _saveExperienceToPreferences();
    notifyListeners();
  }

  Future<void> updateExperienceList(Experience updatedExperience) async {
    int index =
        _experienceList.indexWhere((exp) => exp.id == updatedExperience.id);
    if (index >= 0) {
      _experienceList[index] = updatedExperience;
      await _saveExperienceToPreferences();
      notifyListeners();
    }
  }

  Future<void> setToken(String token) async {
    print('setToken llamado con token: $token');
    _token = token;
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
    print('Token guardado en SharedPreferences');
    notifyListeners();
    print('setToken completado y notificados los listeners');
  }

  Future<void> _syncFcmToken() async {
    try {
      final String? fcmToken = await FirebaseMessaging.instance.getToken();
      final int? userIdValue = userId;

      if (fcmToken != null && fcmToken.isNotEmpty) {
        await updateFcmToken(
          fcmToken,
          authToken: _token,
          userId: userIdValue,
        );
      }
    } catch (e) {
      print('⚠️ Error al sincronizar token FCM: $e');
    }

    // Registrar una sola suscripción a onTokenRefresh para evitar duplicados
    if (_fcmTokenRefreshSub == null) {
      _fcmTokenRefreshSub =
          FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
        final int? userIdValue = userId;
        if (_token != null && _token!.isNotEmpty) {
          await api_service.updateFcmToken(
            newToken,
            authToken: _token,
            userId: userIdValue,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _fcmTokenRefreshSub?.cancel();
    super.dispose();
  }

  Future<void> setAuthToken(String token) async {
    print('setAuthToken llamado con token: $token');
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
    notifyListeners();
    await _syncFcmToken();
  }

  Future<void> setUserData(Map<String, dynamic> userData) async {
    print('setUserData llamado con datos: $userData');

    _userData = userData;

    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('userData', jsonEncode(userData));

    print('Datos de usuario guardados en memoria');

    // 🔥 NUEVO: Configurar topics según rol
    String? role = userRole;

    if (role != null) {
      print('Configurando topics para rol: $role');
      NotificationTopicService.configureTopics(role).then((_) {
        print('DEBUG - Topics FCM configurados para rol: $role');
      }).catchError((e) {
        print('DEBUG - Error al configurar topics FCM al guardar datos: $e');
      });
    } else {
      print('No se pudo detectar el rol para topics');
    }

    notifyListeners();
  }

  Future<void> refreshProfileFromServer() async {
    if (_token != null && userId != null) {
      try {
        final response = await getProfile(_token!, userId!);
        if (response != null && response.containsKey('data')) {
          final userMap = response['data'];
          if (userMap != null && _userData != null) {
            _userData!['user'] = userMap;
            SharedPreferences prefs = await SharedPreferences.getInstance();
            await prefs.setString('userData', jsonEncode(_userData));
            
            final profile = userMap['profile'];
            if (profile != null) {
              _firstName = profile['first_name'];
              _lastName = profile['last_name'];
              _phone = profile['phone_number'];
              _description = profile['description'];
            }
            notifyListeners();
            print('Profile refreshed successfully from server');
          }
        }
      } catch (e) {
        print('Error refreshing profile from server: $e');
      }
    }
  }

  Future<void> setIdentityStatus(String? status) async {
    _identityVerificationStatus = status;
    final prefs = await SharedPreferences.getInstance();
    if (status != null) {
      await prefs.setString('identityVerificationStatus', status);
    } else {
      await prefs.remove('identityVerificationStatus');
    }
    notifyListeners();
  }

  Future<void> refreshProfile() async {
    if (_token == null || userId == null) return;
    try {
      final response = await getProfile(_token!, userId!);
      if (response['success'] == true && response['data'] != null) {
        final userData = response['data'];
        if (userData['user'] != null) {
          _userData = userData;
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('userData', jsonEncode(userData));

          final profile = userData['user']['profile'] ?? {};
          if (profile['verified'] == true) {
            await setIdentityStatus('accepted');
          }
        }
      }

      final identityResponse = await getIdentityVerificationStatus(_token!, userId!);
      if (identityResponse['success'] == true && identityResponse['data'] != null) {
        final status = identityResponse['data']['status'];
        if (status != null && _identityVerificationStatus != 'accepted') {
          await setIdentityStatus(status.toString());
        }
      }
    } catch (e) {
      print('Error refreshing profile: $e');
    }
  }

  Future<void> clearToken() async {
    _token = null;
    _userData = null;

    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    notifyListeners();
  }

  Future<void> saveCertificate(Certificate certificate) async {
    int index = _certificateList
        .indexWhere((cert) => cert.jobTitle == certificate.jobTitle);
    if (index >= 0) {
      _certificateList[index] = certificate;
    } else {
      _certificateList.add(certificate);
    }

    SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<String> certificateJsonList =
        _certificateList.map((cert) => jsonEncode(cert.toJson())).toList();
    await prefs.setString('certificateList', jsonEncode(certificateJsonList));

    notifyListeners();
  }

  Future<Map<String, dynamic>> addCertificateToApi(
      String token, Certificate certificate) async {
    final Map<String, dynamic> certificateData = certificate.toJson()
      ..remove('id');

    final response = await addCertification(token, certificateData);

    if (response['status'] == 200) {
      final responseData = response['data'];
      if (responseData != null && responseData.containsKey('id')) {
        int newCertificateId = responseData['id'];

        final Certificate updatedCertificate =
            certificate.copyWith(id: newCertificateId);
        await saveCertificate(updatedCertificate);
      }
    } else {
      final errors = response['errors'] ?? {};
      if (errors.isNotEmpty) {
        final errorMessages = errors.values.join(', ');
      }

      throw Exception(response['message'] ?? 'Failed to add certificate');
    }

    return response;
  }

  Future<void> removeCertificate(int index) async {
    if (index >= 0 && index < _certificateList.length) {
      _certificateList.removeAt(index);
      SharedPreferences prefs = await SharedPreferences.getInstance();
      final List<String> certificateJsonList =
          _certificateList.map((cert) => jsonEncode(cert.toJson())).toList();
      await prefs.setString('certificateList', jsonEncode(certificateJsonList));

      notifyListeners();
    } else {}
  }

  Future<void> loadCertificates() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    final certificateListString = prefs.getString('certificateList');
    if (certificateListString != null) {
      try {
        final List<dynamic> certificateData = jsonDecode(certificateListString);
        _certificateList = certificateData.map((item) {
          if (item is Map<String, dynamic>) {
            return Certificate.fromJson(item);
          } else if (item is String) {
            return Certificate.fromJson(jsonDecode(item));
          } else {
            throw Exception(
                "Unexpected type in certificate data: ${item.runtimeType}");
          }
        }).toList();
      } catch (e) {}
    } else {
      _certificateList = [];
    }
    notifyListeners();
  }

  Future<Map<String, dynamic>> updateCertificateToApi(
      String token, Certificate certificate) async {
    final Map<String, dynamic> certificationData = certificate.toJson();
    certificationData.remove('id');

    try {
      final response =
          await updateCertification(token, certificate.id, certificationData);

      if (response['status'] == 200) {
        int index =
            _certificateList.indexWhere((cert) => cert.id == certificate.id);
        if (index >= 0) {
          _certificateList[index] = certificate;
        }

        notifyListeners();
        return response;
      } else {
        throw Exception(response['message'] ?? 'Failed to update certificate');
      }
    } catch (e) {
      throw e;
    }
  }

  Future<void> updateUserProfiles(Map<String, dynamic>? updatedProfile) async {
    if (updatedProfile != null && _userData != null) {
      final existingProfile = Map<String, dynamic>.from(
          (_userData!['user']?['profile'] ?? {}) as Map);

      // Construir full_name si tenemos first_name y last_name
      if (updatedProfile['first_name'] != null &&
          updatedProfile['last_name'] != null) {
        updatedProfile['full_name'] =
            '${updatedProfile['first_name']} ${updatedProfile['last_name']}';
      }

      final mergedProfile = {
        ...existingProfile,
        ...updatedProfile,
      };

      print('DEBUG - updateUserProfiles merge profile: $mergedProfile');

      // Actualizar _userData['user']['profile'] sin perder campos existentes
      _userData!['user']['profile'] = mergedProfile;
      _userData!['profile'] = mergedProfile;

      // Actualizar los campos individuales para mantener sincronizados los datos
      if (updatedProfile['first_name'] != null) {
        _firstName = updatedProfile['first_name'];
      }
      if (updatedProfile['last_name'] != null) {
        _lastName = updatedProfile['last_name'];
      }
      if (updatedProfile['phone_number'] != null) {
        _phone = updatedProfile['phone_number'];
      }
      if (updatedProfile['description'] != null) {
        _description = updatedProfile['description'];
      }

      // Guardar en SharedPreferences
      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString('userData', jsonEncode(_userData));

      // Guardar los campos individuales también
      await prefs.setString('firstName', _firstName ?? '');
      await prefs.setString('lastName', _lastName ?? '');
      await prefs.setString('phone', _phone ?? '');
      await prefs.setString('description', _description ?? '');

      notifyListeners();
    } else {}
  }

  void updateProfileImage(String newImageUrl) {
    if (_userData != null && _userData!['user'] != null) {
      // Asegurar que la estructura profile existe
      if (_userData!['user']['profile'] == null) {
        _userData!['user']['profile'] = {};
      }

      // Limpiar y normalizar la URL
      final cleanedUrl = _cleanUrl(newImageUrl);

      // Actualizar la imagen de perfil
      _userData!['user']['profile']['image'] = cleanedUrl;

      // También actualizar profile_image si existe
      _userData!['user']['profile']['profile_image'] = cleanedUrl;

      SharedPreferences.getInstance().then((prefs) {
        prefs.setString('userData', jsonEncode(_userData));
        notifyListeners();
      });
    }
  }

  void updateProfileVideo(String? newVideoUrl) {
    if (_userData != null && _userData!['user'] != null) {
      // Asegurar que la estructura profile existe
      if (_userData!['user']['profile'] == null) {
        _userData!['user']['profile'] = {};
      }

      print(
          'DEBUG - AuthProvider actualizando intro_video con valor: $newVideoUrl');

      // Actualizar la URL del video de introducción
      _userData!['user']['profile']['intro_video'] = newVideoUrl;

      final serializedUserData = jsonEncode(_userData);
      print('DEBUG - AuthProvider userData persistido: $serializedUserData');

      SharedPreferences.getInstance().then((prefs) {
        prefs.setString('userData', serializedUserData);
        notifyListeners();
      });
    }
  }

  String _cleanUrl(String url) {
    // Si la URL ya es completa (comienza con http), devolverla tal como está
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return url;
    }

    // Si la URL es relativa, construir la URL completa
    if (url.startsWith('/')) {
      return '${AppConfig.mediaBaseUrl}${url.substring(1)}';
    }

    // Si la URL no tiene slash inicial, agregarlo
    return '${AppConfig.mediaBaseUrl}$url';
  }

  Future<void> updateUserProfile(Map<String, dynamic> newProfileData) async {
    if (_userData != null) {
      _userData!['profile'] = newProfileData;
      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString('userData', jsonEncode(_userData));
      notifyListeners();
    }
  }

  void setFirstName(String value) {
    _firstName = value;
    saveToPreferences();
    notifyListeners();
  }

  void setLastName(String value) {
    _lastName = value;
    saveToPreferences();
    notifyListeners();
  }

  void setEmail(String value) {
    _email = value;
    saveToPreferences();
    notifyListeners();
  }

  void setPhone(String value) {
    _phone = value;
    saveToPreferences();
    notifyListeners();
  }

  void setCountry(String value) {
    _country = value;
    saveToPreferences();
    notifyListeners();
  }

  void setState(String value) {
    _state = value;
    saveToPreferences();
    notifyListeners();
  }

  void setCity(String value) {
    _city = value;
    saveToPreferences();
    notifyListeners();
  }

  void setZipCode(String value) {
    _zipCode = value;
    saveToPreferences();
    notifyListeners();
  }

  void setDescription(String value) {
    _description = value;
    saveToPreferences();
    notifyListeners();
  }

  void setCompany(String value) {
    _company = value;
    saveToPreferences();
    notifyListeners();
  }

  Future<void> saveToPreferences() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('firstName', _firstName ?? '');
    await prefs.setString('lastName', _lastName ?? '');
    await prefs.setString('email', _email ?? '');
    await prefs.setString('phone', _phone ?? '');
    await prefs.setString('country', _country ?? '');
    await prefs.setString('state', _state ?? '');
    await prefs.setString('city', _city ?? '');
    await prefs.setString('zipCode', _zipCode ?? '');
    await prefs.setString('description', _description ?? '');
    await prefs.setString('company', _company ?? '');
  }

  Future<void> loadFromPreferences() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    _firstName = prefs.getString('firstName') ?? '';
    _lastName = prefs.getString('lastName') ?? '';
    _email = prefs.getString('email') ?? '';
    _phone = prefs.getString('phone') ?? '';
    _country = prefs.getString('country') ?? '';
    _state = prefs.getString('state') ?? '';
    _city = prefs.getString('city') ?? '';
    _zipCode = prefs.getString('zipCode') ?? '';
    _description = prefs.getString('description') ?? '';
    _company = prefs.getString('company') ?? '';

    notifyListeners();
  }

  /// Cierra la sesión del usuario de forma instantánea
  Future<void> logout() async {
    print('DEBUG - Iniciando logout instantáneo');
    final String? tokenToUse = _token;

    // 1. Limpiar datos en memoria de inmediato
    _token = null;
    _userData = null;
    _identityVerificationStatus = null;
    _calendarConnected = false;
    _calendarEmail = null;
    _calendarId = null;
    _calendarStatusFetchedAt = null;
    // Mantener _isSessionLoaded = true; para que el Router no se quede en "cargando"

    _educationList.clear();
    _experienceList.clear();
    _certificateList.clear();

    // Notificar a los listeners DE INMEDIATO para redirigir al HomeScreen
    notifyListeners();

    // 2. Ejecutar limpieza pesada en segundo plano SIN esperar el resultado
    _performBackgroundCleanup(tokenToUse);
  }

  /// Limpia la sesión local cuando el servidor confirmó un 401 real (token revocado),
  /// sin disparar llamadas HTTP de logout/disconnectGoogle que volverían a dar 401.
  Future<void> expireSessionLocally() async {
    _token = null;
    _userData = null;
    _identityVerificationStatus = null;
    _calendarConnected = false;
    _calendarNeedsReconnect = false;
    _calendarEmail = null;
    _calendarId = null;
    _calendarStatusFetchedAt = null;
    _educationList.clear();
    _experienceList.clear();
    _certificateList.clear();
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await Future.wait([
        prefs.remove('token'),
        prefs.remove('userData'),
        prefs.remove('educationList'),
        prefs.remove('experienceList'),
        prefs.remove('certificateList'),
        prefs.remove('identityVerificationStatus'),
        prefs.remove('calendarConnected'),
        prefs.remove('calendarNeedsReconnect'),
        prefs.remove('calendarEmail'),
        prefs.remove('calendarId'),
      ]);
    } catch (e) {
      print('ERROR - expireSessionLocally prefs cleanup: $e');
    }
  }

  Future<void> markTermsAsAccepted() async {
    if (_userData != null && _userData!['user'] != null) {
      _userData!['user']['terms_accepted'] = true;
      _userData!['user']['terms_accepted_at'] =
          DateTime.now().toIso8601String();

      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString('userData', jsonEncode(_userData));

      notifyListeners();

      print('DEBUG - Términos actualizados en SharedPreferences localmente');
    }
  }

  /// Realiza la limpieza de persistencia en segundo plano
  Future<void> _performBackgroundCleanup(String? token) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();

      if (token != null) {
        // 1. Llamar al API de desconexión de Google si corresponde
        try {
          print('Llamando a disconnectGoogle en el backend...');
          final response = await api_service.disconnectGoogle(token);
          print('Response disconnectGoogle: $response');
        } catch (e) {
          print('Error al desconectar Google en backend: $e');
        }

        try {
          print('Desvinculando FCM Token en backend...');
          String? currentFcm = await FirebaseMessaging.instance.getToken();
          if (currentFcm != null) {
            await api_service.detachFcmToken(currentFcm, token);
          }
        } catch (e) {
          print('Error al desvincular FCM token: $e');
        }

        // 2. Llamar al logout del backend para invalidar el token
        try {
          print('Llamando a logout en el backend...');
          final response = await api_service.logout(token);
          print('Response backend logout: $response');
        } catch (e) {
          print('Error en logout del backend: $e');
        }
      }

      // 3. Cerrar sesión de GoogleSignIn en el dispositivo si corresponde
      try {
        final GoogleSignIn googleSignIn = GoogleSignIn();
        if (await googleSignIn.isSignedIn()) {
          print('Cerrando sesión de Google en el dispositivo...');
          await googleSignIn.signOut();
        }
      } catch (e) {
        print('Error al desloguear GoogleSignIn local: $e');
      }

      await Future.wait([
        NotificationTopicService.unsubscribeAll(),
        prefs.remove('token'),
        prefs.remove('userData'),
        prefs.remove('educationList'),
        prefs.remove('experienceList'),
        prefs.remove('certificateList'),
        prefs.remove('firstName'),
        prefs.remove('lastName'),
        prefs.remove('email'),
        prefs.remove('phone'),
        prefs.remove('country'),
        prefs.remove('state'),
        prefs.remove('city'),
        prefs.remove('zipCode'),
        prefs.remove('description'),
        prefs.remove('company'),
        prefs.remove('identityVerificationStatus'),
        prefs.remove('calendarConnected'),
        prefs.remove('calendarEmail'),
        prefs.remove('calendarId'),
      ]);
      print('DEBUG - Limpieza de segundo plano completada');
    } catch (e) {
      print('ERROR - Falló la limpieza de segundo plano: $e');
    }
  }
}
