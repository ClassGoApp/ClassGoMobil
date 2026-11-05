import 'package:flutter/material.dart';

/// Servicio para manejar traducciones de materias desde la API
/// 
/// El backend devuelve materias con un campo `translations` que contiene:
/// ```json
/// {
///   "id": 2,
///   "name": "Matemáticas para Primaria",
///   "translations": {
///     "es": "Matemáticas para Primaria",
///     "en": "Mathematics for Primary School",
///     "pt": "Matemática para o Ensino Primário"
///   }
/// }
/// ```
class SubjectTranslationService {
  /// Idiomas soportados
  static const List<String> supportedLanguages = ['es', 'en', 'pt'];

  /// Obtiene la traducción de una materia según el idioma del dispositivo
  /// 
  /// [subject] - Map con los datos de la materia desde la API
  /// [context] - BuildContext para obtener el locale actual
  /// 
  /// Returns: String con la traducción o el nombre original si no hay traducción
  static String getTranslation(
    Map<String, dynamic> subject,
    BuildContext context,
  ) {
    // Obtener el idioma actual del dispositivo
    final locale = Localizations.localeOf(context);
    final languageCode = _normalizeLanguageCode(locale.languageCode);

    // Si la materia no tiene traducciones, devolver el nombre original
    if (!subject.containsKey('translations') || subject['translations'] == null) {
      return subject['name']?.toString() ?? '';
    }

    final translations = subject['translations'] as Map<String, dynamic>;

    // Intentar obtener la traducción en el idioma actual
    if (translations.containsKey(languageCode) && 
        translations[languageCode] != null && 
        translations[languageCode].toString().isNotEmpty) {
      return translations[languageCode].toString();
    }

    // Fallback a español
    if (translations.containsKey('es') && 
        translations['es'] != null && 
        translations['es'].toString().isNotEmpty) {
      return translations['es'].toString();
    }

    // Último fallback: nombre original
    return subject['name']?.toString() ?? '';
  }

  /// Obtiene la traducción de una materia con idioma específico
  /// 
  /// [subject] - Map con los datos de la materia desde la API
  /// [languageCode] - Código de idioma específico ('es', 'en', 'pt')
  /// 
  /// Returns: String con la traducción o el nombre original si no hay traducción
  static String getTranslationByLanguage(
    Map<String, dynamic> subject,
    String languageCode,
  ) {
    final normalizedCode = _normalizeLanguageCode(languageCode);

    // Si la materia no tiene traducciones, devolver el nombre original
    if (!subject.containsKey('translations') || subject['translations'] == null) {
      return subject['name']?.toString() ?? '';
    }

    final translations = subject['translations'] as Map<String, dynamic>;

    // Intentar obtener la traducción en el idioma especificado
    if (translations.containsKey(normalizedCode) && 
        translations[normalizedCode] != null && 
        translations[normalizedCode].toString().isNotEmpty) {
      return translations[normalizedCode].toString();
    }

    // Fallback a español
    if (translations.containsKey('es') && 
        translations['es'] != null && 
        translations['es'].toString().isNotEmpty) {
      return translations['es'].toString();
    }

    // Último fallback: nombre original
    return subject['name']?.toString() ?? '';
  }

  /// Normaliza el código de idioma a los soportados
  /// 
  /// [languageCode] - Código de idioma (ej: 'es', 'en-US', 'pt-BR')
  /// 
  /// Returns: Código normalizado ('es', 'en', 'pt')
  static String _normalizeLanguageCode(String languageCode) {
    final code = languageCode.toLowerCase().split('-')[0].split('_')[0];
    
    // Mapear variantes a los códigos soportados
    if (code.startsWith('en')) return 'en';
    if (code.startsWith('pt')) return 'pt';
    
    // Por defecto español
    return 'es';
  }

  /// Verifica si una materia tiene traducciones disponibles
  /// 
  /// [subject] - Map con los datos de la materia desde la API
  /// 
  /// Returns: true si tiene traducciones, false en caso contrario
  static bool hasTranslations(Map<String, dynamic> subject) {
    return subject.containsKey('translations') && 
           subject['translations'] != null &&
           subject['translations'] is Map &&
           (subject['translations'] as Map).isNotEmpty;
  }

  /// Obtiene todas las traducciones disponibles de una materia
  /// 
  /// [subject] - Map con los datos de la materia desde la API
  /// 
  /// Returns: Map con todas las traducciones disponibles
  static Map<String, String> getAllTranslations(Map<String, dynamic> subject) {
    if (!hasTranslations(subject)) {
      return {
        'es': subject['name']?.toString() ?? '',
        'en': '',
        'pt': '',
      };
    }

    final translations = subject['translations'] as Map<String, dynamic>;
    return {
      'es': translations['es']?.toString() ?? '',
      'en': translations['en']?.toString() ?? '',
      'pt': translations['pt']?.toString() ?? '',
    };
  }

  static String _normalizeForSearch(String input) {
    return input
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[áàäâã]'), 'a')
        .replaceAll(RegExp(r'[éèëê]'), 'e')
        .replaceAll(RegExp(r'[íìïî]'), 'i')
        .replaceAll(RegExp(r'[óòöôõ]'), 'o')
        .replaceAll(RegExp(r'[úùüû]'), 'u')
        .replaceAll(RegExp(r'[ñ]'), 'n')
        .replaceAll(RegExp(r'[ç]'), 'c');
  }

  /// Verifica si una materia coincide con un keyword en cualquiera de sus traducciones (es, en, pt)
  /// o equivalencias de categorías (como "Exact Sciences" / "Ciencias Exactas")
  static bool matchesKeyword(Map<String, dynamic> subject, String? keyword) {
    if (keyword == null || keyword.trim().isEmpty) return false;
    final normKeyword = _normalizeForSearch(keyword);
    if (normKeyword.isEmpty) return false;

    const Map<String, List<String>> categoryAliases = {
      'exact sciences': [
        'matematicas',
        'mathematics',
        'calculo',
        'calculus',
        'algebra',
        'fisica',
        'physics',
        'estadistica',
        'statistics',
        'geometria',
        'trigonometria',
        'ciencias exactas',
      ],
      'ciencias exactas': [
        'matematicas',
        'mathematics',
        'calculo',
        'calculus',
        'algebra',
        'fisica',
        'physics',
        'estadistica',
        'statistics',
        'geometria',
        'trigonometria',
        'ciencias exactas',
      ],
      'ciencias exatas': [
        'matematicas',
        'mathematics',
        'calculo',
        'calculus',
        'algebra',
        'fisica',
        'physics',
        'estadistica',
        'statistics',
        'geometria',
        'trigonometria',
        'ciencias exactas',
      ],
      'accounting': [
        'contabilidad',
        'accounting',
        'contabilidade',
        'costos',
        'auditoria',
        'finanzas',
        'tributaria',
      ],
      'chemistry': ['quimica', 'chemistry'],
      'programming': [
        'programacion',
        'programming',
        'programacao',
        'software',
        'python',
        'java',
        'javascript',
        'algoritmos',
      ],
      'english': ['ingles', 'english'],
      'music': ['musica', 'music'],
    };

    final List<String> terms = [
      normKeyword,
      if (categoryAliases.containsKey(normKeyword))
        ...categoryAliases[normKeyword]!,
    ];

    final allTrans = getAllTranslations(subject);
    final candidates = <String>[
      subject['name']?.toString() ?? '',
      allTrans['es'] ?? '',
      allTrans['en'] ?? '',
      allTrans['pt'] ?? '',
    ];

    for (final rawCandidate in candidates) {
      if (rawCandidate.isEmpty) continue;
      final normCandidate = _normalizeForSearch(rawCandidate);
      for (final term in terms) {
        if (term.isNotEmpty && normCandidate.contains(term)) {
          return true;
        }
      }
    }
    return false;
  }
}
