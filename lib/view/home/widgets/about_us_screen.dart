import 'dart:convert';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_projects/api_structure/api_service.dart';
import 'package:flutter_projects/styles/app_styles.dart';
import 'package:url_launcher/url_launcher.dart';

class TeamMember {
  final int id;
  final String name;
  final String lastName;
  final String fullName;
  final String role;
  final int order;
  final String? platform;
  final String? platformLink;
  final String? photo;
  final String? photoBase64;

  TeamMember({
    required this.id,
    required this.name,
    required this.lastName,
    required this.fullName,
    required this.role,
    required this.order,
    this.platform,
    this.platformLink,
    this.photo,
    this.photoBase64,
  });

  factory TeamMember.fromJson(Map<String, dynamic> json) {
    final String parsedName = (json['name'] ?? '').toString().trim();
    final String parsedLastName = (json['last_name'] ?? '').toString().trim();
    final String rawFullName = (json['full_name'] ?? '').toString().trim();
    final String computedFullName = rawFullName.isNotEmpty
        ? rawFullName
        : '$parsedName $parsedLastName'.trim();

    final String? rawPlatform = json['platform']?.toString().trim();
    final String? rawPlatformLink = json['platform_link']?.toString().trim();
    final String? rawPhoto = json['photo']?.toString().trim();
    final String? rawPhotoBase64 = json['photo_base64']?.toString().trim();

    return TeamMember(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      name: parsedName,
      lastName: parsedLastName,
      fullName: computedFullName,
      role: (json['role'] ?? '').toString().trim(),
      order: int.tryParse(json['order']?.toString() ?? '') ?? 1,
      platform: (rawPlatform != null && rawPlatform.isNotEmpty)
          ? rawPlatform
          : null,
      platformLink: (rawPlatformLink != null && rawPlatformLink.isNotEmpty)
          ? rawPlatformLink
          : null,
      photo: (rawPhoto != null && rawPhoto.isNotEmpty) ? rawPhoto : null,
      photoBase64: (rawPhotoBase64 != null && rawPhotoBase64.isNotEmpty)
          ? rawPhotoBase64
          : null,
    );
  }
}

class AboutUsScreen extends StatefulWidget {
  const AboutUsScreen({super.key});

  @override
  State<AboutUsScreen> createState() => _AboutUsScreenState();
}

class _AboutUsScreenState extends State<AboutUsScreen> {
  static const String _titleFont = AppFonts.heading;
  static const String _bodyFont = AppFonts.body;

  late Future<List<TeamMember>> _teamFuture;

  @override
  void initState() {
    super.initState();
    _teamFuture = getTeamMembers();
  }

  Future<void> _refreshTeam() async {
    final future = getTeamMembers();
    setState(() {
      _teamFuture = future;
    });
    try {
      await future;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF9F6),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Color(0xFF023047)),
        title: const Text(
          'Sobre Nosotros',
          style: TextStyle(
            fontFamily: _titleFont,
            color: Color(0xFF023047),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: RefreshIndicator(
        color: const Color(0xFFFB8500),
        onRefresh: _refreshTeam,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: ClampingScrollPhysics(),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF023047), Color(0xFF0E3A4F)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF023047).withOpacity(0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      right: -50,
                      bottom: -50,
                      child: Container(
                        width: 200,
                        height: 200,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.03),
                        ),
                      ),
                    ),
                    Positioned(
                      left: -20,
                      top: -20,
                      child: Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.03),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          vertical: 40, horizontal: 24),
                      child: Column(
                        children: [
                          Image.asset(
                            'assets/images/tugo2.webp',
                            height: 140,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                height: 80,
                                width: 80,
                                decoration: BoxDecoration(
                                  color:
                                      const Color(0xFFFB8500).withOpacity(0.15),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: const Color(0xFFFB8500)
                                          .withOpacity(0.5),
                                      width: 2),
                                ),
                                child: const Icon(Icons.rocket_launch_rounded,
                                    size: 48, color: Color(0xFFFB8500)),
                              );
                            },
                          ),
                          const SizedBox(height: 24),
                          const Text(
                            'Tu futuro empieza hoy',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontFamily: _titleFont,
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                letterSpacing: -0.5),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Diseñando la nueva era de la educación',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontFamily: _bodyFont,
                                fontSize: 14,
                                color: Colors.white.withOpacity(0.8)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                      width: 4,
                      height: 80,
                      decoration: BoxDecoration(
                          color: const Color(0xFF219EBC),
                          borderRadius: BorderRadius.circular(4))),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('¿Quiénes Somos?',
                            style: TextStyle(
                                fontFamily: _titleFont,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF023047))),
                        const SizedBox(height: 8),
                        Text(
                          'Somos una plataforma de tutorías en línea que conecta a estudiantes de todas las edades con tutores expertos. Ofrecemos una experiencia accesible y de calidad, independientemente de tu ubicación u horario.',
                          style: TextStyle(
                              fontFamily: _bodyFont,
                              fontSize: 15,
                              height: 1.6,
                              color: Colors.black.withOpacity(0.75)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 40),
              _buildModernInfoCard(
                icon: Icons.flag_rounded,
                iconColor: const Color(0xFF219EBC),
                title: 'Nuestra Misión',
                subtitle: 'Compartir conocimientos sin barreras.',
                bodyText:
                    'Proporcionamos una plataforma educativa de tutorías virtuales accesibles las 24 horas, dirigida a toda persona que quiera compartir su conocimiento, con contenidos que abarcan desde nivel universitario hasta habilidades técnicas.',
              ),
              _buildModernInfoCard(
                icon: Icons.visibility_rounded,
                iconColor: const Color(0xFFFB8500),
                title: 'Nuestra Visión',
                subtitle: 'Impulsar el crecimiento del aprendizaje.',
                bodyText:
                    'Ser la plataforma líder en tutorías virtuales, fomentando el aprendizaje continuo y la accesibilidad educativa en todas las áreas del conocimiento a nivel global.',
              ),
              const SizedBox(height: 10),
              Divider(color: Colors.grey.withOpacity(0.2), thickness: 1),
              const SizedBox(height: 20),
              const Text('Nuestro Equipo',
                  style: TextStyle(
                      fontFamily: _titleFont,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF023047))),
              const SizedBox(height: 20),
              FutureBuilder<List<TeamMember>>(
                future: _teamFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                        padding: EdgeInsets.all(40.0),
                        child: Center(
                            child: CircularProgressIndicator(
                                color: Color(0xFFFB8500))));
                  } else if (snapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Column(
                          children: [
                            const Icon(Icons.error_outline,
                                color: Colors.red, size: 40),
                            const SizedBox(height: 10),
                            Text('Error al cargar el equipo',
                                style: TextStyle(
                                    fontFamily: _bodyFont, color: Colors.red)),
                            TextButton(
                              onPressed: () => setState(
                                  () => _teamFuture = getTeamMembers()),
                              child: const Text("Reintentar"),
                            )
                          ],
                        ),
                      ),
                    );
                  } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const Center(
                        child: Text("Aún no hay miembros registrados."));
                  }

                  final team = snapshot.data!;
                  final sortedTeam = List<TeamMember>.from(team)
                    ..sort((a, b) {
                      final orderCmp = a.order.compareTo(b.order);
                      if (orderCmp != 0) return orderCmp;
                      return a.id.compareTo(b.id);
                    });

                  // Respetamos el campo `order` definido desde el panel Admin en Web:
                  // - order == 1: Nivel principal (_TeamCardHero)
                  // - order == 2: Segundo nivel (_TeamCardListStyle)
                  // - order >= 3 (o cualquier otro): Grid de equipo (_TeamCardGridStyle)
                  final level1Members =
                      sortedTeam.where((m) => m.order == 1).toList();
                  final level2Members =
                      sortedTeam.where((m) => m.order == 2).toList();
                  final gridMembers = sortedTeam
                      .where((m) => m.order != 1 && m.order != 2)
                      .toList();

                  return Column(
                    children: [
                      for (int i = 0; i < level1Members.length; i++) ...[
                        _TeamCardHero(
                            member: level1Members[i],
                            titleFont: _titleFont,
                            bodyFont: _bodyFont),
                        if (i < level1Members.length - 1 ||
                            level2Members.isNotEmpty ||
                            gridMembers.isNotEmpty)
                          const SizedBox(height: 20),
                      ],
                      for (int i = 0; i < level2Members.length; i++) ...[
                        _TeamCardListStyle(
                            member: level2Members[i],
                            titleFont: _titleFont,
                            bodyFont: _bodyFont),
                        if (i < level2Members.length - 1 ||
                            gridMembers.isNotEmpty)
                          const SizedBox(height: 20),
                      ],
                      if (gridMembers.isNotEmpty)
                        GridView.builder(
                          physics: const NeverScrollableScrollPhysics(),
                          shrinkWrap: true,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 16,
                            mainAxisSpacing: 16,
                            childAspectRatio: 0.82,
                          ),
                          itemCount: gridMembers.length,
                          itemBuilder: (context, index) {
                            return _TeamCardGridStyle(
                                member: gridMembers[index],
                                titleFont: _titleFont,
                                bodyFont: _bodyFont);
                          },
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildModernInfoCard(
      {required IconData icon,
      required Color iconColor,
      required String title,
      required String subtitle,
      required String bodyText}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 20,
              offset: const Offset(0, 8))
        ],
      ),
      child: Stack(
        children: [
          Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(height: 4, color: iconColor)),
          Positioned(
              right: -10,
              bottom: -10,
              child: Icon(icon, size: 120, color: iconColor.withOpacity(0.04))),
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                          color: iconColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(14)),
                      child: Icon(icon, color: iconColor, size: 26),
                    ),
                    const SizedBox(width: 16),
                    Text(title,
                        style: TextStyle(
                            fontFamily: _titleFont,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF023047))),
                  ],
                ),
                const SizedBox(height: 20),
                Text(subtitle,
                    style: const TextStyle(
                        fontFamily: _titleFont,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87)),
                const SizedBox(height: 8),
                Text(bodyText,
                    style: TextStyle(
                        fontFamily: _bodyFont,
                        fontSize: 14,
                        height: 1.6,
                        color: Colors.black.withOpacity(0.65))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MemberAvatar extends StatelessWidget {
  final TeamMember member;
  final double radius;
  final double fontSize;

  static const String _defaultAvatarAsset = 'assets/images/default_avatar.png';

  // Respaldo local (hardcoded) en caso de que no cargue la imagen del servidor o Base64
  static const Map<String, String> memberImageMap = {
    'gabriel': 'assets/images/home/team/Gabriel.jpeg',
    'jhonny': 'assets/images/home/team/Jhonny.webp',
    'oscar': 'assets/images/home/team/Oscar.png',
    'mireya': 'assets/images/home/team/Mireya.png',
    'sebastian': 'assets/images/home/team/Sebastian.png',
  };

  const _MemberAvatar(
      {required this.member, required this.radius, required this.fontSize});

  String _normalizeKey(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[áàäâ]'), 'a')
        .replaceAll(RegExp(r'[éèëê]'), 'e')
        .replaceAll(RegExp(r'[íìïî]'), 'i')
        .replaceAll(RegExp(r'[óòöô]'), 'o')
        .replaceAll(RegExp(r'[úùüû]'), 'u')
        .replaceAll(RegExp(r'[ñ]'), 'n');
  }

  String? _findHardcodedAsset() {
    final normalizedName = _normalizeKey(member.name);
    final normalizedFull = _normalizeKey(member.fullName);

    if (memberImageMap.containsKey(normalizedName)) {
      return memberImageMap[normalizedName];
    }
    for (final entry in memberImageMap.entries) {
      if (normalizedName.contains(entry.key) ||
          normalizedFull.contains(entry.key)) {
        return entry.value;
      }
    }
    return null;
  }

  String? _resolveServerUrl(String? rawUrl) {
    if (rawUrl == null || rawUrl.trim().isEmpty) return null;
    final trimmed = rawUrl.trim();
    if (trimmed.startsWith('data:image')) return trimmed;

    try {
      final apiUri = Uri.parse(baseUrl);
      final origin =
          '${apiUri.scheme}://${apiUri.host}${apiUri.hasPort ? ':${apiUri.port}' : ''}';

      if (trimmed.startsWith('/')) {
        return Uri.encodeFull('$origin$trimmed');
      }
      if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
        final clean = trimmed.startsWith('storage/')
            ? trimmed
            : 'storage/$trimmed';
        return Uri.encodeFull('$origin/$clean');
      }

      final parsed = Uri.parse(trimmed);
      if (parsed.host == 'localhost' || parsed.host == '127.0.0.1') {
        final replaced = parsed.replace(
          scheme: apiUri.scheme,
          host: apiUri.host,
          port: apiUri.hasPort ? apiUri.port : null,
        );
        return replaced.toString();
      }
      return Uri.encodeFull(trimmed);
    } catch (_) {
      return Uri.encodeFull(trimmed);
    }
  }

  Uint8List? _decodeBase64Image(String dataUriOrBase64) {
    try {
      final clean = dataUriOrBase64.contains(',')
          ? dataUriOrBase64.split(',').last.trim()
          : dataUriOrBase64.trim();
      if (clean.isEmpty) return null;
      return base64Decode(clean);
    } catch (e) {
      debugPrint('Error decodificando imagen Base64 de ${member.name}: $e');
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFFE3F2FD),
      ),
      clipBehavior: Clip.antiAlias,
      child: _buildAvatarImage(),
    );
  }

  Widget _buildAvatarImage() {
    // 1. Intentar con imagen Base64 del servidor (si viene en photoBase64 o en photo)
    final String? base64Source =
        (member.photoBase64 != null && member.photoBase64!.isNotEmpty)
            ? member.photoBase64
            : (member.photo != null && member.photo!.startsWith('data:image')
                ? member.photo
                : null);

    if (base64Source != null) {
      final bytes = _decodeBase64Image(base64Source);
      if (bytes != null) {
        return Image.memory(
          bytes,
          fit: BoxFit.cover,
          width: radius * 2,
          height: radius * 2,
          errorBuilder: (context, error, stackTrace) {
            // Si falla el Base64, intentar URL de red o fallback local
            return _buildNetworkOrFallbackImage();
          },
        );
      }
    }

    // 2. Intentar con URL de red del servidor, y si falla usar fallback local o default
    return _buildNetworkOrFallbackImage();
  }

  Widget _buildNetworkOrFallbackImage() {
    final String? resolvedUrl = _resolveServerUrl(member.photo);

    if (resolvedUrl != null &&
        (resolvedUrl.startsWith('http://') ||
            resolvedUrl.startsWith('https://'))) {
      return CachedNetworkImage(
        imageUrl: resolvedUrl,
        fit: BoxFit.cover,
        width: radius * 2,
        height: radius * 2,
        placeholder: (context, url) => Center(
          child: SizedBox(
            width: radius * 0.6,
            height: radius * 0.6,
            child: const CircularProgressIndicator(
              strokeWidth: 2,
              color: Color(0xFF219EBC),
            ),
          ),
        ),
        errorWidget: (context, url, error) {
          debugPrint('Error cargando imagen del servidor ($resolvedUrl): $error');
          return _buildLocalOrDefaultFallback();
        },
      );
    }

    return _buildLocalOrDefaultFallback();
  }

  /// Respaldo: 1) Imagen hardcodeada si coincide el nombre, 2) Imagen por defecto, 3) Iniciales
  Widget _buildLocalOrDefaultFallback() {
    final String? localImage = _findHardcodedAsset();

    if (localImage != null) {
      return Image.asset(
        localImage,
        fit: BoxFit.cover,
        width: radius * 2,
        height: radius * 2,
        errorBuilder: (context, error, stackTrace) {
          debugPrint('Error cargando imagen local: $localImage - $error');
          return _buildDefaultAvatar();
        },
      );
    }

    return _buildDefaultAvatar();
  }

  Widget _buildDefaultAvatar() {
    return Image.asset(
      _defaultAvatarAsset,
      fit: BoxFit.cover,
      width: radius * 2,
      height: radius * 2,
      errorBuilder: (context, error, stackTrace) {
        return _buildInitials();
      },
    );
  }

  /// Muestra las iniciales del nombre como último recurso para que nunca dé error
  Widget _buildInitials() {
    return Center(
      child: Text(
        member.name.isNotEmpty ? member.name[0].toUpperCase() : '?',
        style: TextStyle(
          color: const Color(0xFF023047),
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _TeamCardHero extends StatelessWidget {
  final TeamMember member;
  final String titleFont;
  final String bodyFont;

  const _TeamCardHero(
      {required this.member, required this.titleFont, required this.bodyFont});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showMemberModal(context, member, titleFont, bodyFont),
      child: Container(
        height: 180,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
              colors: [Color(0xFF023047), Color(0xFF219EBC)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight),
          boxShadow: [
            BoxShadow(
                color: const Color(0xFF219EBC).withOpacity(0.3),
                blurRadius: 20,
                offset: const Offset(0, 8))
          ],
        ),
        child: Stack(
          children: [
            Positioned(
                right: -30,
                top: -30,
                child: Container(
                    width: 150,
                    height: 150,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.1)))),
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                              color: const Color(0xFFFB8500),
                              borderRadius: BorderRadius.circular(20)),
                          child: Text(member.role.toUpperCase(),
                              style: TextStyle(
                                  fontFamily: titleFont,
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.0)),
                        ),
                        const SizedBox(height: 12),
                        Text(member.fullName,
                            style: TextStyle(
                                fontFamily: titleFont,
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                        shape: BoxShape.circle, color: Colors.white),
                    child:
                        _MemberAvatar(member: member, radius: 40, fontSize: 28),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TeamCardListStyle extends StatelessWidget {
  final TeamMember member;
  final String titleFont;
  final String bodyFont;

  const _TeamCardListStyle(
      {required this.member, required this.titleFont, required this.bodyFont});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _showMemberModal(context, member, titleFont, bodyFont),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: const Border(
              left: BorderSide(color: Color(0xFFFB8500), width: 4)),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 15,
                offset: const Offset(0, 6))
          ],
        ),
        child: Row(
          children: [
            _MemberAvatar(member: member, radius: 32, fontSize: 22),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(member.fullName,
                      style: TextStyle(
                          fontFamily: titleFont,
                          color: const Color(0xFF023047),
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(member.role,
                      style: TextStyle(
                          fontFamily: bodyFont,
                          color: const Color(0xFF219EBC),
                          fontSize: 14,
                          fontWeight: FontWeight.w700)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: const Color(0xFFF4F4FB),
                  borderRadius: BorderRadius.circular(10)),
              child: const Icon(Icons.arrow_forward_ios,
                  color: Color(0xFF023047), size: 14),
            ),
          ],
        ),
      ),
    );
  }
}

class _TeamCardGridStyle extends StatelessWidget {
  final TeamMember member;
  final String titleFont;
  final String bodyFont;

  const _TeamCardGridStyle(
      {required this.member, required this.titleFont, required this.bodyFont});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _showMemberModal(context, member, titleFont, bodyFont),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 15,
                offset: const Offset(0, 6))
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(
                    height: 6,
                    decoration: const BoxDecoration(
                        color: Color(0xFF219EBC),
                        borderRadius:
                            BorderRadius.vertical(top: Radius.circular(20))))),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: const Color(0xFF219EBC).withOpacity(0.3),
                            width: 2)),
                    child:
                        _MemberAvatar(member: member, radius: 35, fontSize: 24),
                  ),
                  const SizedBox(height: 16),
                  Text(member.name,
                      style: TextStyle(
                          fontFamily: titleFont,
                          color: const Color(0xFF023047),
                          fontSize: 17,
                          fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  Text(member.role,
                      style: TextStyle(
                          fontFamily: bodyFont,
                          color: const Color(0xFF585858),
                          fontSize: 13,
                          fontWeight: FontWeight.w600),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void _showMemberModal(BuildContext context, TeamMember member, String titleFont,
    String bodyFont) {
  final bool hasLink =
      member.platformLink != null && member.platformLink!.isNotEmpty;
  final String platformLabel =
      (member.platform != null && member.platform!.isNotEmpty)
          ? '${member.platform![0].toUpperCase()}${member.platform!.substring(1)}'
          : 'Red Social';

  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (context) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                    color: const Color(0xFFEAEAEA),
                    borderRadius: BorderRadius.circular(10))),
            const SizedBox(height: 24),
            _MemberAvatar(member: member, radius: 55, fontSize: 36),
            const SizedBox(height: 16),
            Text(member.fullName,
                style: TextStyle(
                    fontFamily: titleFont,
                    color: const Color(0xFF023047),
                    fontSize: 26,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(member.role,
                style: TextStyle(
                    fontFamily: bodyFont,
                    color: const Color(0xFFFB8500),
                    fontSize: 16,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: hasLink
                    ? () async {
                        final Uri url = Uri.parse(member.platformLink!);
                        try {
                          await launchUrl(url,
                              mode: LaunchMode.externalApplication);
                        } catch (e) {
                          debugPrint('Error al intentar abrir la URL: $e');
                        }
                      }
                    : null,
                icon: Icon(hasLink ? Icons.link : Icons.link_off,
                    color: hasLink ? Colors.white : Colors.grey.shade500),
                label: Text(
                  hasLink
                      ? "Perfil en $platformLabel"
                      : "Sin enlace configurado",
                  style: TextStyle(
                      fontFamily: titleFont,
                      color: hasLink ? Colors.white : Colors.grey.shade500,
                      fontWeight: FontWeight.bold,
                      fontSize: 16),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF023047),
                  disabledBackgroundColor: Colors.grey.shade200,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      );
    },
  );
}
