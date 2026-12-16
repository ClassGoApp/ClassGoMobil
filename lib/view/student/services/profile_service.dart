import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_projects/api_structure/api_service.dart';

class ProfileService {
  /// Obtiene la URL de la imagen de perfil del usuario.
  /// Devuelve `null` si no está disponible o si ocurre un error.
  static Future<String?> fetchProfileImage(int userId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/user/$userId/profile-image'),
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['profile_image'] as String?;
      }
    } catch (_) {}
    return null;
  }
}
