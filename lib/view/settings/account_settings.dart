import 'package:flutter/material.dart';
import 'package:flutter_projects/api_structure/api_service.dart';
import 'package:flutter_projects/base_components/custom_snack_bar.dart';
import 'package:flutter_projects/l10n/app_localizations.dart';
import 'package:flutter_projects/provider/auth_provider.dart';
import 'package:flutter_projects/services/session_guard.dart';
import 'package:flutter_projects/styles/app_styles.dart';
import 'package:provider/provider.dart';

/// Cambio de contraseña autenticado 100% dentro de la app (Historia 5).
/// Armonizado con la identidad ClassGo Navy `#023047` + Outfit / Manrope.
class AccountSettings extends StatefulWidget {
  const AccountSettings({super.key});

  @override
  State<AccountSettings> createState() => _AccountSettingsState();
}

class _AccountSettingsState extends State<AccountSettings> {
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;

  String? _passwordError;
  String? _confirmError;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _updatePassword() async {
    final l10n = AppLocalizations.of(context)!;
    final pass = _passwordController.text;
    final confirm = _confirmPasswordController.text;

    String? passErr;
    String? confirmErr;

    if (pass.isEmpty) {
      passErr = l10n.passwordRequired;
    } else if (pass.length < 8) {
      passErr = l10n.passwordLengthError;
    }

    if (confirm.isEmpty) {
      confirmErr = l10n.confirmPasswordRequired;
    } else if (pass != confirm) {
      confirmErr = l10n.passwordMismatch;
    }

    setState(() {
      _passwordError = passErr;
      _confirmError = confirmErr;
    });

    if (passErr != null || confirmErr != null) {
      return;
    }

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;
    final userId = authProvider.userId;

    if (token == null || token.isEmpty || userId == null) {
      await SessionGuard.handleUnauthorized(context);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final responseData = await updatePassword(
        {'password': pass, 'confirm': confirm},
        token,
        userId,
      );

      if (!mounted) return;
      final status = responseData['status'];

      if (status == 401) {
        setState(() => _isLoading = false);
        await SessionGuard.handleUnauthorized(context);
        return;
      }

      if (status == 200) {
        _passwordController.clear();
        _confirmPasswordController.clear();
        CustomToast.show(
          context,
          responseData['message']?.toString() ??
              'Contraseña actualizada correctamente.',
          isSuccess: true,
          duration: const Duration(seconds: 4),
        );
      } else {
        CustomToast.show(
          context,
          responseData['message']?.toString() ??
              'No se pudo actualizar la contraseña.',
          isSuccess: false,
          duration: const Duration(seconds: 4),
        );
      }
    } catch (error) {
      if (!mounted) return;
      CustomToast.show(
        context,
        l10n.passwordUpdateError(
          error.toString().replaceFirst('Exception: ', ''),
        ),
        isSuccess: false,
        duration: const Duration(seconds: 4),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  InputDecoration _fieldDecoration({
    required String hint,
    required IconData icon,
    required bool obscure,
    required VoidCallback onToggleObscure,
    bool hasError = false,
  }) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      prefixIcon: Icon(icon, size: 20, color: AppColors.primaryColor),
      suffixIcon: IconButton(
        icon: Icon(
          obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          size: 20,
          color: const Color(0xFF5D7084),
        ),
        onPressed: onToggleObscure,
      ),
      hintStyle: const TextStyle(
        fontFamily: 'Manrope',
        fontSize: 14.5,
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
    final l10n = AppLocalizations.of(context)!;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: AppColors.primaryGreen,
        appBar: AppBar(
          backgroundColor: AppColors.primaryGreen,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 20,
              color: Colors.white,
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text(
            l10n.passwordSettings,
            style: const TextStyle(
              fontFamily: 'Outfit',
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.changePassword,
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Usa al menos 8 caracteres. Por seguridad, al guardar se cerrarán las sesiones en otros dispositivos.',
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontSize: 13.5,
                        color: Colors.white.withValues(alpha: 0.8),
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 24),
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
                        hint: l10n.newPassword,
                        icon: Icons.lock_outline_rounded,
                        obscure: _obscurePassword,
                        hasError: _passwordError != null,
                        onToggleObscure: () => setState(
                            () => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                    _fieldError(_passwordError),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _confirmPasswordController,
                      obscureText: _obscureConfirm,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _isLoading ? null : _updatePassword(),
                      style: const TextStyle(
                        fontFamily: 'Manrope',
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryColor,
                      ),
                      decoration: _fieldDecoration(
                        hint: l10n.confirmPassword,
                        icon: Icons.verified_user_outlined,
                        obscure: _obscureConfirm,
                        hasError: _confirmError != null,
                        onToggleObscure: () =>
                            setState(() => _obscureConfirm = !_obscureConfirm),
                      ),
                    ),
                    _fieldError(_confirmError),
                    const SizedBox(height: 22),
                    SizedBox(
                      height: 54,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _updatePassword,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.brandCyan,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor:
                              AppColors.brandCyan.withValues(alpha: 0.6),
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
                            : Text(
                                l10n.update,
                                style: const TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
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
      ),
    );
  }
}
