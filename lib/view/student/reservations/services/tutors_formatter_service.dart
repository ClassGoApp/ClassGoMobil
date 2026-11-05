import 'package:flutter_projects/api_structure/api_service.dart';

/// Resuelve una ruta de imagen para garantizar que sea una URL completa HTTP/HTTPS.
String resolveTutorAvatarUrl(String? rawUrl) {
  if (rawUrl == null) return '';
  final trimmed = rawUrl.trim();
  if (trimmed.isEmpty) return '';
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    return trimmed;
  }
  final hostBase = baseUrl.replaceAll(RegExp(r'/api/?$'), '');
  final cleanPath = trimmed
      .replaceFirst(RegExp(r'^/+'), '')
      .replaceFirst(RegExp(r'^storage/+'), '');
  return '$hostBase/storage/$cleanPath';
}

/// Parsea cualquier valor dinámico (num o String) a double?.
double? parseTutorPrice(dynamic rawPrice) {
  if (rawPrice == null) return null;
  if (rawPrice is num) return rawPrice.toDouble();
  final str = rawPrice
      .toString()
      .replaceAll(RegExp(r'[^0-9.,]'), '')
      .replaceAll(',', '.')
      .trim();
  if (str.isEmpty) return null;
  return double.tryParse(str);
}

/// Normaliza la respuesta de getAvailableTutors junto con getVerifiedTutorsPhotos
/// y devuelve una lista enriquecida con `id`, `name`, `avatar`, `price`, `rating`,
/// `reviews_count`, `reviews`, `tagline`, `completed_courses` y `raw`.
Future<List<Map<String, dynamic>>> fetchTutorsSimple(
  String? token,
  String keyword, {
  int? subjectId,
}) async {
  Map<int, String> highResPhotos = {};
  Map<int, double> photoPrices = {};

  final results = await Future.wait([
    getAvailableTutors(
      token,
      keyword: keyword,
      subjectId: subjectId,
    ).catchError((_) => <String, dynamic>{}),
    getVerifiedTutorsPhotos(token).catchError((_) => <String, dynamic>{}),
  ]);

  final dynamic resp = results[0];
  final dynamic photosResp = results[1];

  if (photosResp is Map && photosResp['data'] is List) {
    for (final item in (photosResp['data'] as List)) {
      if (item is Map && item['id'] != null) {
        final int? tId = item['id'] is int
            ? item['id'] as int
            : int.tryParse(item['id'].toString());
        if (tId != null) {
          final img = item['profile_image']?.toString() ?? '';
          if (img.isNotEmpty) {
            highResPhotos[tId] = resolveTutorAvatarUrl(img);
          }
          final p = parseTutorPrice(item['price']);
          if (p != null) {
            photoPrices[tId] = p;
          }
        }
      }
    }
  }

  List<dynamic> raw = [];
  if (resp == null) return [];

  if (resp is Map) {
    if (resp.containsKey('data')) {
      final d = resp['data'];
      if (d is Map && d.containsKey('list')) {
        raw = d['list'] ?? [];
      } else if (d is List) {
        raw = d;
      } else if (d is Map && d.containsKey('tutors')) {
        raw = d['tutors'] ?? [];
      } else if (d is Map && d.containsKey('data') && d['data'] is List) {
        raw = d['data'] ?? [];
      }
    } else if (resp.containsKey('list')) {
      raw = resp['list'] ?? [];
    } else {
      try {
        raw = resp.values.firstWhere((v) => v is List, orElse: () => [])
            as List<dynamic>;
      } catch (_) {
        raw = [];
      }
    }
  } else if (resp is List) {
    raw = resp;
  }

  return raw.map<Map<String, dynamic>>((e) {
    final Map<String, dynamic> item =
        e is Map ? Map<String, dynamic>.from(e) : {'name': e.toString()};

    final Map<String, dynamic> profile = item['profile'] is Map
        ? Map<String, dynamic>.from(item['profile'])
        : <String, dynamic>{};

    final dynamic rawId = item['id'] ?? profile['user_id'] ?? profile['id'];
    final int? tutorIdInt =
        rawId is int ? rawId : int.tryParse(rawId?.toString() ?? '');

    String name = (profile['full_name'] ??
            profile['name'] ??
            '${profile['first_name'] ?? ''} ${profile['last_name'] ?? ''}')
        .toString()
        .trim();
    if (name.isEmpty) {
      name =
          item['name']?.toString() ?? item['full_name']?.toString() ?? 'Tutor';
    }

    // Resolver avatar (priorizando verified-tutors-photos como en SearchTutorsScreen)
    String avatarUrl = '';
    if (tutorIdInt != null &&
        highResPhotos.containsKey(tutorIdInt) &&
        highResPhotos[tutorIdInt]!.isNotEmpty) {
      avatarUrl = highResPhotos[tutorIdInt]!;
    } else {
      final candidate = (profile['image'] ??
              profile['profile_image'] ??
              item['avatar'] ??
              item['image'] ??
              '')
          .toString();
      avatarUrl = resolveTutorAvatarUrl(candidate);
    }

    // Resolver precio real del tutor
    double? price;
    const possiblePriceKeys = [
      'price',
      'price_per_hour',
      'hourly_rate',
      'price_from',
      'min_price',
      'rate',
    ];
    for (final key in possiblePriceKeys) {
      if (profile.containsKey(key) && profile[key] != null) {
        price = parseTutorPrice(profile[key]);
        if (price != null) break;
      }
      if (item.containsKey(key) && item[key] != null) {
        price = parseTutorPrice(item[key]);
        if (price != null) break;
      }
    }
    if (price == null &&
        tutorIdInt != null &&
        photoPrices.containsKey(tutorIdInt)) {
      price = photoPrices[tutorIdInt];
    }

    // Resolver rating y reseñas
    final double rating = item['avg_rating'] != null
        ? (item['avg_rating'] is num
            ? (item['avg_rating'] as num).toDouble()
            : double.tryParse(item['avg_rating'].toString()) ?? 0.0)
        : 0.0;

    final List<Map<String, dynamic>> reviewsList = <Map<String, dynamic>>[];
    if (item['reviews'] is List) {
      for (final r in (item['reviews'] as List)) {
        if (r is Map) {
          reviewsList.add(Map<String, dynamic>.from(r));
        }
      }
    }

    final int reviewsCount = item['total_reviews'] is int
        ? item['total_reviews'] as int
        : (int.tryParse(item['total_reviews']?.toString() ?? '') ??
            reviewsList.length);

    final int completedCourses = item['completed_courses_count'] is int
        ? item['completed_courses_count'] as int
        : (int.tryParse(item['completed_courses_count']?.toString() ?? '') ??
            0);

    final String tagline = (profile['tagline'] ??
            item['tagline'] ??
            item['title'] ??
            profile['description'] ??
            '')
        .toString()
        .trim();

    return {
      'id': tutorIdInt ?? rawId,
      'name': name,
      'avatar': avatarUrl,
      'title': tagline,
      'tagline': (profile['tagline'] ?? '').toString(),
      'description': (profile['description'] ?? '').toString(),
      'intro_video': (profile['intro_video'] ?? '').toString(),
      'price': price,
      'rating': rating,
      'reviews_count': reviewsCount,
      'reviews': reviewsList,
      'completed_courses': completedCourses,
      'raw': item,
    };
  }).toList();
}
