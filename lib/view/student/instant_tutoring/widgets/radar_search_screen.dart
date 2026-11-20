import 'package:flutter/material.dart';
import 'package:flutter_projects/base_components/confirm_dialog.dart';
import 'package:flutter_projects/styles/app_styles.dart';
import 'package:flutter_projects/view/student/instant_tutoring/logic/radar_controller.dart';
import 'package:flutter_projects/view/student/instant_tutoring/widgets/tutor_card.dart';
import 'package:flutter_projects/view/student/instant_tutoring/widgets/student_payment_screen.dart';
import 'package:flutter_projects/view/student/reservations/request_schedule_screen.dart';
import 'package:flutter_projects/l10n/app_localizations.dart';
import 'dart:math';

import 'radar_painter.dart';

const String _kFontFamily = 'manrope';
const String _kTitleFont = 'outfit';

class RadarSearchScreen extends StatefulWidget {
  final String subjectName;
  final String subjectId;
  final int timerSeconds;
  final bool isRecovered;
  final bool isDirect;  // Modo directo vs broadcast
  final int? tutorId;   // ID del tutor específico
  final String? tutorName;  // Nombre del tutor (opcional)
  final String? initialBatchId; // ID de batch ya creado

  const RadarSearchScreen({
    super.key,
    required this.subjectName,
    required this.subjectId,
    this.timerSeconds = 300,
    required this.isRecovered,
    this.isDirect = false,
    this.tutorId,
    this.tutorName,
    this.initialBatchId,
  });

  @override
  State<RadarSearchScreen> createState() => _RadarSearchScreenState();
}

class _RadarSearchScreenState extends State<RadarSearchScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _radarAnimController;
  late RadarController _logicController;

  @override
  void initState() {
    super.initState();
    _radarAnimController = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();
    
    // ✅ Pasar los nuevos parámetros al controller
    _logicController = RadarController(
      subjectId: widget.subjectId,
      subjectName: widget.subjectName,
      initialSeconds: widget.timerSeconds,
      isDirect: widget.isDirect,
      tutorId: widget.tutorId,
      tutorName: widget.tutorName,
      initialBatchId: widget.initialBatchId,
    );
  }

  @override
  void dispose() {
    _radarAnimController.dispose();
    _logicController.dispose();
    super.dispose();
  }

  String _formatTime(int totalSeconds) {
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return "$minutes:$seconds";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _logicController,
          builder: (context, _) {
            if (_logicController.isTimeout &&
                _radarAnimController.isAnimating) {
              _radarAnimController.stop();
            }

            return AnimatedSwitcher(
              duration: const Duration(milliseconds: 500),
              child: (_logicController.isSearching || _logicController.isTimeout)
                  ? _buildRadarView()
                  : _buildFoundTutorsView(),
            );
          },
        ),
      ),
    );
  }

  Widget _buildRadarView() {
    final l10n = AppLocalizations.of(context)!;
    final isTimeout = _logicController.isTimeout;
    final errorMsg = _logicController.errorMessage;
    final bool hasDirectTutor = widget.isDirect && (widget.tutorName != null && widget.tutorName!.trim().isNotEmpty);

    String statusSubtitle;
    if (errorMsg != null) {
      statusSubtitle = errorMsg;
    } else if (isTimeout) {
      statusSubtitle = hasDirectTutor
          ? '${widget.tutorName} no pudo responder a tiempo.'
          : l10n.timeoutMessage;
    } else {
      statusSubtitle = hasDirectTutor
          ? 'Esperando respuesta de ${widget.tutorName}...'
          : l10n.searchingForTutors;
    }

    return Column(
      key: const ValueKey('radar'),
      children: [
        const SizedBox(height: 60),
        
        Text(
          _formatTime(_logicController.currentSeconds),
          style: TextStyle(
            fontFamily: _kTitleFont,
            fontSize: 48,
            fontWeight: FontWeight.w800,
            color: (isTimeout || errorMsg != null) ? AppColors.redColor : AppColors.brandBlue,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Text(
            statusSubtitle,
            style: TextStyle(
                fontFamily: _kFontFamily,
                color: (isTimeout || errorMsg != null) ? AppColors.redColor : AppColors.greyColor,
                fontSize: 16,
                fontWeight: FontWeight.w600),
            textAlign: TextAlign.center,
          ),
        ),
        if (hasDirectTutor && !isTimeout && errorMsg == null) ...[
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32.0),
            child: Text(
              'Tu solicitud directa fue enviada. El tutor tiene 5 minutos para aceptar.',
              style: TextStyle(
                fontFamily: _kFontFamily,
                color: AppColors.greyColor.withOpacity(0.8),
                fontSize: 13,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.brandBlue.withOpacity(0.08),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: AppColors.brandBlue.withOpacity(0.1)),
          ),
          child: Text(
            widget.subjectName,
            style: const TextStyle(
                fontFamily: _kTitleFont,
                color: AppColors.brandBlue,
                fontWeight: FontWeight.w800,
                fontSize: 16),
          ),
        ),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1.0,
              child: Padding(
                padding: const EdgeInsets.all(40.0),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: AnimatedBuilder(
                        animation: _radarAnimController,
                        builder: (context, child) => CustomPaint(painter: RadarPainter(_radarAnimController.value)),
                      ),
                    ),
                    AnimatedBuilder(
                      animation: _radarAnimController,
                      builder: (context, child) {
                        return Container(
                          width: 65 + (30 * sin(_radarAnimController.value * pi * 2).abs()),
                          height: 65 + (30 * sin(_radarAnimController.value * pi * 2).abs()),
                          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.brandCyan.withOpacity(0.3), width: 1.5)),
                        );
                      },
                    ),
                    Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.whiteColor,
                          boxShadow: [
                            BoxShadow(
                                color: AppColors.brandBlue.withOpacity(0.15),
                                blurRadius: 20)
                          ]),
                      child: Icon(
                          isTimeout
                              ? Icons.timer_off_rounded
                              : Icons.school_rounded,
                          color: isTimeout
                              ? AppColors.redColor
                              : AppColors.brandBlue,
                          size: 32),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (isTimeout || errorMsg != null)
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.brandCyan,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 0,
                    ),
                    onPressed: () {
                      final int subId = int.tryParse(widget.subjectId) ?? 0;
                      final subjectMap = {'id': subId, 'name': widget.subjectName};
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => RequestScheduleScreen(
                            subjects: [subjectMap],
                            selectedSubject: subjectMap,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.more_time, color: Colors.white),
                    label: const Text(
                      "Solicitar Horario",
                      style: TextStyle(fontFamily: _kFontFamily, fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.brandBlue,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 0,
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      l10n.newRequest,
                      style: TextStyle(fontFamily: _kFontFamily, fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          )
        else ...[
          const Spacer(),
          TextButton.icon(
            onPressed: _logicController.isCancelling
                ? null
                : () => _confirmCancel(context),
            icon: _logicController.isCancelling
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.redColor,
                    ),
                  )
                : const Icon(Icons.close_rounded, size: 20),
            label: Text(
              _logicController.isCancelling
                  ? "Cancelando..."
                  : "Cancelar búsqueda",
              style: const TextStyle(
                fontFamily: _kFontFamily,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.redColor,
            ),
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }

  Future<void> _confirmCancel(BuildContext context) async {
    final confirmed = await ConfirmDialog.show(
      context: context,
      icon: Icons.close_rounded,
      iconColor: Colors.redAccent,
      title: "Cancelar búsqueda",
      message: "¿Seguro que deseas cancelar esta solicitud de tutoría? Podrás volver a elegir otra materia e intentarlo de nuevo.",
      cancelLabel: "No, volver",
      confirmLabel: "Sí, cancelar",
      confirmColor: Colors.redAccent,
    );

    if (confirmed == true && mounted) {
      final ok = await _logicController.cancelBatch();
      if (mounted) {
        FocusManager.instance.primaryFocus?.unfocus();
        FocusScope.of(context).unfocus();
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ok ? "Búsqueda cancelada" : "No se pudo cancelar"),
          ),
        );
      }
    }
  }

  Widget _buildFoundTutorsView() {
    final l10n = AppLocalizations.of(context)!;
    
    return Column(
      key: const ValueKey('list'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 30, 24, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(l10n.tutorsReady, style: const TextStyle(fontFamily: _kTitleFont, fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.blackColor)),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                        color: AppColors.whiteColor,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.dividerColor)),
                    child: Text(
                      _formatTime(_logicController.currentSeconds),
                      style: const TextStyle(
                          fontFamily: _kTitleFont,
                          color: AppColors.brandBlue,
                          fontWeight: FontWeight.w800,
                          fontFeatures: [FontFeature.tabularFigures()]),
                    ),
                  )
                ],
              ),
              const SizedBox(height: 8),
              
              Text.rich(
                TextSpan(
                  style: const TextStyle(fontFamily: _kFontFamily, color: AppColors.greyColor, fontSize: 14),
                  children: [
                    TextSpan(text: 'Han respondido a tu solicitud de '),
                    TextSpan(text: widget.subjectName, style: const TextStyle(fontWeight: FontWeight.w800)),
                    TextSpan(text: '.'),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            physics: const BouncingScrollPhysics(),
            itemCount: _logicController.acceptedTutors.length,
            itemBuilder: (context, index) {
              final tutor = _logicController.acceptedTutors[index];

              return TutorCard(
                tutor: tutor,
                subjectName: widget.subjectName,
                onAccept: () async {
                  if (_logicController.isProcessing) return;

                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(l10n.confirmingTutor), duration: const Duration(seconds: 1)));
                  
                  final resultado = await _logicController.confirmTutor(tutor.id);

                  if (context.mounted) {
                    if (resultado['success'] == true) {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => StudentPaymentScreen(
                            tutor: tutor,
                            subjectName: widget.subjectName,
                            bookingId: resultado['booking_id'],
                            batchId: int.tryParse(_logicController.batchId ?? ''),
                          ),
                        ),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text(resultado['message'] ??
                                'Error al elegir tutor'),
                            backgroundColor: Colors.red),
                      );
                    }
                  }
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
