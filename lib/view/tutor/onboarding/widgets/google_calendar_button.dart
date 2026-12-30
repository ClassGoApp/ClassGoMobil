import 'package:flutter/material.dart';
import 'package:flutter_projects/base_components/custom_snack_bar.dart';
import 'package:flutter_projects/l10n/app_localizations.dart';
import 'package:flutter_projects/provider/auth_provider.dart';
import 'package:flutter_projects/services/google_calendar_service.dart';
import 'package:flutter_projects/services/session_guard.dart';
import 'package:provider/provider.dart';

/// Tarjeta o botón de conexión con Google Calendar.
///
/// - `actionOnly: true` (banner de inicio): solo el CTA de Google sin tarjeta anidada.
/// - `compact: false` (onboarding): tarjeta completa con CTA de conexión.
/// - `compact: true`  (perfil): indicador de estado + acción (conectar/desconectar).
///
/// El estado real vive en el backend; este widget solo lo refleja.
class GoogleCalendarButton extends StatefulWidget {
  const GoogleCalendarButton({
    super.key,
    this.compact = false,
    this.autoRefresh = true,
    this.actionOnly = false,
    this.buttonLabel,
  });

  final bool compact;
  final bool autoRefresh;
  final bool actionOnly;
  final String? buttonLabel;

  @override
  State<GoogleCalendarButton> createState() => _GoogleCalendarButtonState();
}

class _GoogleCalendarButtonState extends State<GoogleCalendarButton>
    with WidgetsBindingObserver {
  // Paleta oficial de Google
  static const Color _googleBlue = Color(0xFF4285F4);
  static const Color _googleGreen = Color(0xFF34A853);
  static const Color _googleBorder = Color(0xFFDADCE0);
  static const Color _googleGreyText = Color(0xFF5F6368);

  bool _isConnecting = false;
  bool _isDisconnecting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    if (widget.autoRefresh) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _refreshStatus());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Al volver del navegador (consentimiento de Google) se actualiza el estado.
    if (state == AppLifecycleState.resumed) {
      _refreshStatus();
    }
  }

  Future<void> _refreshStatus() async {
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    if (auth.token == null) return;
    await auth.refreshCalendarStatus();
  }

  Future<void> _connect() async {
    final auth = context.read<AuthProvider>();
    final l10n = AppLocalizations.of(context)!;

    if (auth.token == null || auth.token!.trim().isEmpty) {
      await SessionGuard.handleUnauthorized(
        context,
        customMessage:
            'Tu sesión fue cerrada. Inicia sesión para conectar Google Calendar.',
      );
      return;
    }
    if (_isConnecting) return;

    setState(() => _isConnecting = true);

    // Mismo cliente web de Google que usa la web (project 695). El backend
    // genera la URL y canjea el código; la app solo abre el navegador.
    await _connectViaBrowser(auth.token!, l10n);
  }

  Future<void> _connectViaBrowser(String token, AppLocalizations l10n) async {
    final result =
        await GoogleCalendarService.instance.requestAuthUrlDetailed(token);
    if (!mounted) return;

    if (result.isUnauthorized) {
      setState(() => _isConnecting = false);
      await SessionGuard.handleUnauthorized(
        context,
        customMessage:
            'Tu sesión fue cerrada. Inicia sesión para conectar Google Calendar.',
      );
      return;
    }

    if (!result.isSuccess) {
      setState(() => _isConnecting = false);
      _showMessage(
        result.isNetworkError
            ? 'Sin conexión a internet. Verifica tu red e intenta de nuevo.'
            : l10n.googleCalendarError,
        isError: true,
      );
      return;
    }

    final opened =
        await GoogleCalendarService.instance.openAuthUrl(result.authUrl!);
    if (!mounted) return;

    setState(() => _isConnecting = false);

    if (!opened) {
      _showMessage(
        'No se pudo abrir el navegador para autorizar Google Calendar.',
        isError: true,
      );
      return;
    }

    _showMessage(l10n.googleCalendarBrowserHint, isWarning: true);
  }

  Future<void> _disconnect() async {
    final auth = context.read<AuthProvider>();
    final l10n = AppLocalizations.of(context)!;

    setState(() => _isDisconnecting = true);
    final ok = await auth.disconnectGoogleCalendar();
    if (!mounted) return;

    setState(() => _isDisconnecting = false);
    _showMessage(
      ok ? l10n.googleCalendarDisconnected : l10n.googleCalendarError,
      isError: !ok,
    );
  }

  void _showMessage(
    String message, {
    bool isError = false,
    bool isWarning = false,
  }) {
    if (!mounted) return;
    CustomToast.show(
      context,
      message,
      isSuccess: !isError && !isWarning,
      isWarning: isWarning,
      duration: const Duration(seconds: 4),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final auth = context.watch<AuthProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final connected = auth.calendarConnected;
    final calendarName = auth.calendarEmail;

    if (widget.actionOnly) {
      return SizedBox(
        width: double.infinity,
        child: connected
            ? _buildDisconnectButton(l10n)
            : _buildGoogleButton(l10n),
      );
    }

    final cardColor = connected
        ? (isDark ? const Color(0xFF10251A) : const Color(0xFFF1F8F4))
        : (isDark ? const Color(0xFF1E222A) : Colors.white);
    final borderColor = connected
        ? _googleGreen.withValues(alpha: 0.35)
        : (isDark ? const Color(0xFF2C2C2C) : const Color(0xFFE8EAED));
    final titleColor = isDark ? Colors.white : const Color(0xFF202124);
    final subtitleColor = isDark ? const Color(0xFF9AA0A6) : _googleGreyText;

    return Container(
      padding: EdgeInsets.all(widget.compact ? 16 : 18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(widget.compact ? 18 : 16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _GoogleCalendarMark(),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.googleCalendarTitle,
                      style: TextStyle(
                        fontFamily: 'outfit',
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: titleColor,
                        letterSpacing: -0.1,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 5),
                    _StatusLine(
                      connected: connected,
                      label: connected
                          ? l10n.googleCalendarConnected
                          : l10n.googleCalendarNotConnected,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(left: 50),
            child: Text(
              connected
                  ? (calendarName ?? l10n.googleCalendarConnected)
                  : l10n.googleCalendarConnectSubtitle,
              style: TextStyle(
                fontFamily: 'manrope',
                fontSize: 12,
                height: 1.35,
                color: subtitleColor,
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: connected
                ? _buildDisconnectButton(l10n)
                : _buildGoogleButton(l10n),
          ),
        ],
      ),
    );
  }

  /// Botón con el diseño oficial de Google (blanco, borde, logo de Google).
  Widget _buildGoogleButton(AppLocalizations l10n) {
    final busy = _isConnecting;

    return SizedBox(
      height: 44,
      child: OutlinedButton(
        onPressed: busy ? null : _connect,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF3C4043),
          side: const BorderSide(color: _googleBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          elevation: 0,
        ),
        child: busy
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(_googleBlue),
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/images/google_logo.png',
                    width: 18,
                    height: 18,
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      widget.buttonLabel ?? l10n.googleCalendarConnectButton,
                      style: const TextStyle(
                        fontFamily: 'outfit',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF023047),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildDisconnectButton(AppLocalizations l10n) {
    final busy = _isDisconnecting;

    return SizedBox(
      height: 40,
      child: OutlinedButton(
        onPressed: busy ? null : _disconnect,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: _googleGreyText,
          side: const BorderSide(color: _googleBorder),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        ),
        child: busy
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(_googleGreyText),
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.link_off_rounded, size: 17),
                  const SizedBox(width: 8),
                  Text(
                    l10n.googleCalendarDisconnectButton,
                    style: const TextStyle(
                      fontFamily: 'outfit',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Icono tipo Google Calendar (cabecera azul + hoja blanca).
class _GoogleCalendarMark extends StatelessWidget {
  const _GoogleCalendarMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: const Color(0xFFE8EAED)),
      ),
      child: Column(
        children: [
          Container(
            height: 10,
            width: double.infinity,
            color: const Color(0xFF4285F4),
          ),
          const Expanded(
            child: Center(
              child: Icon(
                Icons.calendar_today_rounded,
                size: 16,
                color: Color(0xFF4285F4),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Línea de estado con punto de color ("● Conectado" / "● Sin conectar").
class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.connected, required this.label});

  final bool connected;
  final String label;

  static const Color _connectedColor = Color(0xFF34A853);
  static const Color _disconnectedColor = Color(0xFF9AA0A6);

  @override
  Widget build(BuildContext context) {
    final color = connected ? _connectedColor : _disconnectedColor;

    return Row(
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'outfit',
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
