import 'package:material_ui/material_ui.dart';

import '../config/animation_config.dart';
import '../config/app_theme.dart';

enum AppButtonVariant { primary, secondary, subtle }

/// Tombol kustom "Midnight Velvet" tanpa garis tepi generik.
/// Tidak meminta fokus keyboard agar tombol `Space` di meja tidak terperangkap.
class AppButton extends StatefulWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.secondary,
    this.width,
    this.alignment = Alignment.center,
    this.leadingIcon,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final double? width;
  final AlignmentGeometry alignment;
  final IconData? leadingIcon;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final hovered = enabled && _hovered;

    final Color bgColor;
    final TextStyle textStyle;
    final List<BoxShadow> shadows;
    final EdgeInsetsGeometry padding;

    switch (widget.variant) {
      case AppButtonVariant.primary:
        bgColor = !enabled
            ? AppTheme.surfaceElevated
            : (hovered ? const Color(0xFFF0B774) : AppTheme.accent);
        textStyle = AppTheme.primaryButtonTextStyle.copyWith(
          color: enabled ? AppTheme.cardBackBase : AppTheme.textDisabled,
        );
        shadows = enabled ? AppTheme.primaryButtonShadows : const [];
        padding = const EdgeInsets.symmetric(
          horizontal: AppTheme.spaceLg,
          vertical: AppTheme.spaceMd,
        );
      case AppButtonVariant.secondary:
        bgColor = hovered ? AppTheme.secondaryButtonHover : const Color(0x00000000);
        textStyle = AppTheme.secondaryButtonTextStyle.copyWith(
          color: !enabled
              ? AppTheme.textDisabled
              : (hovered ? AppTheme.accent : AppTheme.textPrimary),
        );
        shadows = const [];
        padding = const EdgeInsets.symmetric(
          horizontal: AppTheme.spaceMd,
          vertical: AppTheme.spaceMd - 2,
        );
      case AppButtonVariant.subtle:
        bgColor = !enabled
            ? AppTheme.slotRecessedFill
            : (hovered ? AppTheme.accent : AppTheme.surfaceElevated);
        textStyle = AppTheme.buttonTextStyle.copyWith(
          color: !enabled
              ? AppTheme.textDisabled
              : (hovered ? AppTheme.cardBackBase : AppTheme.textPrimary),
        );
        shadows = enabled && hovered
            ? AppTheme.slotOccupiedShadows
            : const [];
        padding = const EdgeInsets.symmetric(
          horizontal: AppTheme.spaceMd,
          vertical: AppTheme.spaceSm + 2,
        );
    }

    final liftY = hovered && widget.variant == AppButtonVariant.primary
        ? -2.0
        : 0.0;

    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: AnimationConfig.hoverDuration,
          curve: AnimationConfig.curve,
          width: widget.width,
          padding: padding,
          transformAlignment: Alignment.center,
          transform: Matrix4.translationValues(0.0, liftY, 0.0),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
            boxShadow: shadows,
          ),
          alignment: widget.alignment,
          child: Row(
            mainAxisSize: widget.width == null
                ? MainAxisSize.min
                : MainAxisSize.max,
            mainAxisAlignment: widget.alignment == Alignment.centerLeft
                ? MainAxisAlignment.start
                : MainAxisAlignment.center,
            children: [
              if (widget.variant == AppButtonVariant.secondary) ...[
                AnimatedContainer(
                  duration: AnimationConfig.hoverDuration,
                  curve: AnimationConfig.curve,
                  width: 3,
                  height: hovered ? 16 : 0,
                  margin: EdgeInsets.only(right: hovered ? AppTheme.spaceSm : 0),
                  decoration: BoxDecoration(
                    color: AppTheme.accent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
              if (widget.leadingIcon != null) ...[
                Icon(
                  widget.leadingIcon,
                  size: 18,
                  color: textStyle.color,
                ),
                const SizedBox(width: AppTheme.spaceSm),
              ],
              Text(widget.label, style: textStyle),
            ],
          ),
        ),
      ),
    );
  }
}
