import 'package:flutter/material.dart';
import 'package:flutter_projects/styles/app_styles.dart';

class CustomToast extends StatelessWidget {
  final String message;
  final bool isSuccess;
  final bool isWarning;
  final bool showIcon;
  final String? actionLabel;
  final VoidCallback? onActionPressed;

  const CustomToast({
    Key? key,
    required this.message,
    this.isSuccess = true,
    this.isWarning = false,
    this.showIcon = true,
    this.actionLabel,
    this.onActionPressed,
  }) : super(key: key);

  static void show(
    BuildContext context,
    String message, {
    bool isSuccess = true,
    bool isWarning = false,
    bool showIcon = true,
    String? actionLabel,
    VoidCallback? onActionPressed,
    Duration? duration,
  }) {
    final overlayState = Overlay.maybeOf(context);
    if (overlayState == null) return;

    late final OverlayEntry overlayEntry;
    overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        top: 100.0,
        left: 16.0,
        right: 16.0,
        child: CustomToast(
          message: message,
          isSuccess: isSuccess,
          isWarning: isWarning,
          showIcon: showIcon,
          actionLabel: actionLabel,
          onActionPressed: onActionPressed == null
              ? null
              : () {
                  if (overlayEntry.mounted) {
                    overlayEntry.remove();
                  }
                  onActionPressed();
                },
        ),
      ),
    );

    overlayState.insert(overlayEntry);

    final effectiveDuration = duration ??
        (actionLabel != null
            ? const Duration(seconds: 5)
            : const Duration(seconds: 2));

    Future.delayed(effectiveDuration, () {
      if (overlayEntry.mounted) {
        overlayEntry.remove();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    Color iconColor;
    IconData iconData;

    if (isWarning) {
      iconColor = AppColors.brandOrange;
      iconData = Icons.info_outline_rounded;
    } else if (isSuccess) {
      iconColor = Colors.green;
      iconData = Icons.check_circle;
    } else {
      iconColor = AppColors.redColor;
      iconData = Icons.cancel;
    }

    return SafeArea(
      child: Material(
        type: MaterialType.transparency,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 15.0),
          decoration: BoxDecoration(
            color: AppColors.whiteColor,
            borderRadius: BorderRadius.circular(20.0),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (showIcon) ...[
                Icon(
                  iconData,
                  color: iconColor,
                  size: 30.0,
                ),
                const SizedBox(width: 12.0),
              ],
              Expanded(
                child: Text(
                  message,
                  textAlign: showIcon ? TextAlign.start : TextAlign.center,
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                      fontFamily: 'SF-Pro-Text',
                      fontWeight: FontWeight.w500,
                      fontStyle: FontStyle.normal,
                      fontSize: FontSize.scale(context, 14),
                      color: AppColors.greyColor),
                ),
              ),
              if (actionLabel != null && onActionPressed != null) ...[
                const SizedBox(width: 10.0),
                TextButton(
                  onPressed: onActionPressed,
                  style: TextButton.styleFrom(
                    backgroundColor: AppColors.brandBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12.0,
                      vertical: 8.0,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                  ),
                  child: Text(
                    actionLabel!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}