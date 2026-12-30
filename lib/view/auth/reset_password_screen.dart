import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_projects/api_structure/api_service.dart';
import 'package:flutter_projects/base_components/custom_snack_bar.dart';
import 'package:flutter_projects/styles/app_styles.dart';
import 'package:flutter_projects/view/auth/login_screen.dart';
import 'package:flutter_projects/view/home/home_screen.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Restablecimiento de contraseña 100% dentro de la app (Historia 5).
///
/// Armonizado visualmente con LoginScreen y RegisterScreen (canvas ClassGo Navy
/// `#023047`, logo SVG oficial, campos blancos limpios y tipografía Outfit + Manrope).
class ResetPassword extends StatefulWidget {
  const ResetPassword({super.key});

  static bool isValidEmail(String email) {
    return RegExp(
      r"^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-zA-Z0-9-]+(\.[a-zA-Z0-9-]+)+$",
    ).hasMatch(email.trim());
  }

  static bool isValidResetCode(String code) {
    return RegExp(r'^\d{6}$').hasMatch(code.trim());
  }

  @override
  State<ResetPassword> createState() => _ResetPasswordState();
}

class _ResetPasswordState extends State<ResetPassword> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

  bool _codeSent = false;
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  String? _emailError;
  String? _codeError;
  String? _passwordError;
  String? _confirmError;

  Timer? _resendTimer;
  int _resendSeconds = 0;

  @override
  void dispose() {
    _resendTimer?.cancel();
    _emailController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _startResendCooldown() {
    _resendTimer?.cancel();
    setState(() => _resendSeconds = 60);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        timer.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds--);
      }
    });
  }

  Future<void> _sendCode() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      setState(() => _emailError = 'Ingresa tu correo electrónico');
      return;
    }
    if (!ResetPassword.isValidEmail(email)) {
      setState(() => _emailError = 'Ingresa un correo electrónico válido');
      return;
    }

    setState(() {
      _emailError = null;
      _isLoading = true;
    });

    try {
      final res = await sendPasswordResetCode(email);
      if (!mounted) return;
      setState(() {
        _codeSent = true;
        _isLoading = false;
      });
      _startResendCooldown();
      CustomToast.show(
        context,
        res['message']?.toString() ??
            'Código enviado. Revisa tu bandeja de correo.',
        isSuccess: true,
        duration: const Duration(seconds: 4),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      CustomToast.show(
        context,
        e.toString().replaceFirst('Exception: ', ''),
        isSuccess: false,
        duration: const Duration(seconds: 4),
      );
    }
  }

  Future<void> _confirmReset() async {
    final code = _codeController.text.trim();
    final pass = _passwordController.text;
    final confirm = _confirmController.text;

    String? codeErr;
    String? passErr;
    String? confirmErr;

    if (!ResetPassword.isValidResetCode(code)) {
      codeErr = 'Ingresa el código de 6 dígitos enviado a tu correo';
    }
    if (pass.length < 8) {
      passErr = 'La contraseña debe tener al menos 8 caracteres';
    }
    if (confirm.isEmpty) {
      confirmErr = 'Confirma tu nueva contraseña';
    } else if (pass != confirm) {
      confirmErr = 'Las contraseñas no coinciden';
    }

    setState(() {
      _codeError = codeErr;
      _passwordError = passErr;
      _confirmError = confirmErr;
    });

    if (codeErr != null || passErr != null || confirmErr != null) {
      return;
    }

    setState(() => _isLoading = true);

    try {
      final res = await resetPasswordWithCode(
        email: _emailController.text.trim(),
        code: code,
        password: pass,
        passwordConfirmation: confirm,
      );
      if (!mounted) return;

      CustomToast.show(
        context,
        res['message']?.toString() ?? 'Contraseña actualizada correctamente.',
        isSuccess: true,
        duration: const Duration(seconds: 4),
      );

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => LoginScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      CustomToast.show(
        context,
        e.toString().replaceFirst('Exception: ', ''),
        isSuccess: false,
        duration: const Duration(seconds: 4),
      );
    }
  }

  InputDecoration _fieldDecoration({
    required String hint,
    required IconData icon,
    bool hasError = false,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      prefixIcon: Icon(icon, size: 20, color: AppColors.primaryColor),
      suffixIcon: suffixIcon,
      hintStyle: const TextStyle(
        fontFamily: 'Manrope',
        fontSize: 14.5,
        letterSpacing: 0,
        color: Color(0xFF7B8C9C),
        fontWeight: FontWeight.w500,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: hasError
            ? const BorderSide(color: AppColors.redColor, width: 1.5)
            : BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: hasError ? AppColors.redColor : AppColors.brandCyan,
          width: 2,
        ),
      ),
    );
  }

  Widget _fieldError(String? error) {
    if (error == null || error.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6, left: 4),
      child: Text(
        error,
        style: const TextStyle(
          fontFamily: 'Manrope',
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: Color(0xFFFFB4AB),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: AppColors.primaryGreen,
        body: SafeArea(
          child: Column(
            children: [
              // Barra superior coherente con LoginScreen y RegisterScreen
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 16, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 20,
                        color: Colors.white,
                      ),
                      onPressed: _isLoading
                          ? null
                          : () {
                              if (_codeSent) {
                                setState(() => _codeSent = false);
                              } else {
                                Navigator.of(context).pop();
                              }
                            },
                    ),
                    TextButton(
                      onPressed: _isLoading
                          ? null
                          : () {
                              Navigator.pushAndRemoveUntil(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const HomeScreen(),
                                ),
                                (_) => false,
                              );
                            },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'INICIO',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.4,
                            ),
                          ),
                          const SizedBox(width: 8),
                          SvgPicture.asset(
                            AppImages.forwardArrow,
                            width: 14,
                            height: 14,
                            colorFilter: const ColorFilter.mode(
                              Colors.white,
                              BlendMode.srcIn,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SvgPicture.asset(
                            AppImages.logo,
                            width: 136,
                            height: 136,
                            alignment: Alignment.center,
                          ),
                          const SizedBox(height: 18),
                          Text(
                            _codeSent
                                ? 'Ingresa tu código'
                                : 'Restablecer contraseña',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _codeSent
                                ? 'Enviamos un código de 6 dígitos a\n${_emailController.text.trim()}'
                                : 'Ingresa tu correo registrado y te enviaremos un código de 6 dígitos aquí mismo.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Manrope',
                              fontSize: 14.5,
                              color: Colors.white.withValues(alpha: 0.82),
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 32),

                          if (!_codeSent) ...[
                            TextField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) =>
                                  _isLoading ? null : _sendCode(),
                              style: const TextStyle(
                                fontFamily: 'Manrope',
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryColor,
                              ),
                              decoration: _fieldDecoration(
                                hint: 'Correo electrónico',
                                icon: Icons.mail_outline_rounded,
                                hasError: _emailError != null,
                              ),
                            ),
                            _fieldError(_emailError),
                            const SizedBox(height: 20),
                            SizedBox(
                              height: 54,
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _sendCode,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.brandCyan,
                                  foregroundColor: Colors.white,
                                  disabledBackgroundColor: AppColors.brandCyan
                                      .withValues(alpha: 0.6),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: _isLoading
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2.4,
                                        ),
                                      )
                                    : const Text(
                                        'Enviar código',
                                        style: TextStyle(
                                          fontFamily: 'Outfit',
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                              ),
                            ),
                          ] else ...[
                            TextField(
                              controller: _codeController,
                              keyboardType: TextInputType.number,
                              maxLength: 6,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 8,
                                color: AppColors.primaryColor,
                              ),
                              decoration: _fieldDecoration(
                                hint: '6 dígitos',
                                icon: Icons.pin_outlined,
                                hasError: _codeError != null,
                                suffixIcon: const SizedBox(width: 48),
                              ).copyWith(counterText: ''),
                            ),
                            _fieldError(_codeError),
                            const SizedBox(height: 14),
                            TextField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              style: const TextStyle(
                                fontFamily: 'Manrope',
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryColor,
                              ),
                              decoration: _fieldDecoration(
                                hint: 'Nueva contraseña (mín. 8 caracteres)',
                                icon: Icons.lock_outline_rounded,
                                hasError: _passwordError != null,
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    size: 20,
                                    color: const Color(0xFF5D7084),
                                  ),
                                  onPressed: () => setState(() =>
                                      _obscurePassword = !_obscurePassword),
                                ),
                              ),
                            ),
                            _fieldError(_passwordError),
                            const SizedBox(height: 14),
                            TextField(
                              controller: _confirmController,
                              obscureText: _obscureConfirm,
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) =>
                                  _isLoading ? null : _confirmReset(),
                              style: const TextStyle(
                                fontFamily: 'Manrope',
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryColor,
                              ),
                              decoration: _fieldDecoration(
                                hint: 'Confirmar nueva contraseña',
                                icon: Icons.verified_user_outlined,
                                hasError: _confirmError != null,
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscureConfirm
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    size: 20,
                                    color: const Color(0xFF5D7084),
                                  ),
                                  onPressed: () => setState(
                                      () => _obscureConfirm = !_obscureConfirm),
                                ),
                              ),
                            ),
                            _fieldError(_confirmError),
                            const SizedBox(height: 20),
                            SizedBox(
                              height: 54,
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _confirmReset,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.brandCyan,
                                  foregroundColor: Colors.white,
                                  disabledBackgroundColor: AppColors.brandCyan
                                      .withValues(alpha: 0.6),
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: _isLoading
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2.4,
                                        ),
                                      )
                                    : const Text(
                                        'Guardar nueva contraseña',
                                        style: TextStyle(
                                          fontFamily: 'Outfit',
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                TextButton(
                                  onPressed: _isLoading
                                      ? null
                                      : () => setState(() => _codeSent = false),
                                  child: Text(
                                    'Cambiar correo',
                                    style: TextStyle(
                                      fontFamily: 'Manrope',
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color:
                                          Colors.white.withValues(alpha: 0.8),
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: (_isLoading || _resendSeconds > 0)
                                      ? null
                                      : _sendCode,
                                  child: Text(
                                    _resendSeconds > 0
                                        ? 'Reenviar en ${_resendSeconds}s'
                                        : 'Reenviar código',
                                    style: TextStyle(
                                      fontFamily: 'Manrope',
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: _resendSeconds > 0
                                          ? Colors.white.withValues(alpha: 0.55)
                                          : const Color(0xFF8ECAE6),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],

                          const SizedBox(height: 24),
                          Center(
                            child: TextButton(
                              onPressed: _isLoading
                                  ? null
                                  : () {
                                      Navigator.pushReplacement(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => LoginScreen(),
                                        ),
                                      );
                                    },
                              child: const Text(
                                'Volver a iniciar sesión',
                                style: TextStyle(
                                  fontFamily: 'Manrope',
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
