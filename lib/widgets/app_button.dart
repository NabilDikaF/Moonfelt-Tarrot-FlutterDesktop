import 'package:material_ui/material_ui.dart';

import '../config/animation_config.dart';
import '../config/app_theme.dart';

enum AppButtonVariant { primary, secondary, subtle }

enum AppButtonSize { large, medium, small }

/// Tombol kustom "Midnight Velvet" tanpa garis tepi generik.
/// Tidak meminta fokus keyboard agar tombol `Space` di meja tidak terperangkap.
class AppButton extends StatefulWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.secondary,
    this.size = AppButtonSize.medium,
    this.width,
    this.alignment = Alignment.center,
    this.leadingIcon,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppButtonSize size;
  final double? width;
  final AlignmentGeometry alignment;
  final IconData? leadingIcon;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  bool _hovered = false;

  double get _resolvedHeight => switch (widget.size) {
    AppButtonSize.large => AppTheme.buttonHeightLarge,
    AppButtonSize.medium => AppTheme.buttonHeightMedium,
    AppButtonSize.small => AppTheme.buttonHeightSmall,
  };

  double get _horizontalPadding => switch (widget.size) {
    AppButtonSize.large =>
      widget.variant == AppButtonVariant.primary
          ? AppTheme.spaceLg
          : AppTheme.spaceMd,
    AppButtonSize.medium =>
      widget.variant == AppButtonVariant.primary
          ? AppTheme.spaceLg
          : AppTheme.spaceMd + 4,
    AppButtonSize.small => AppTheme.spaceMd,
  };

  double get _fontSize => switch ((widget.variant, widget.size)) {
    (AppButtonVariant.primary, AppButtonSize.large) => 16.0,
    (AppButtonVariant.primary, AppButtonSize.medium) => 14.0,
    (AppButtonVariant.primary, AppButtonSize.small) => 13.0,
    (_, AppButtonSize.large) => 16.0,
    (_, AppButtonSize.medium) => 14.0,
    (_, AppButtonSize.small) => 14.0,
  };

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final hovered = enabled && _hovered;

    final Color bgColor;
    final TextStyle textStyle;
    final List<BoxShadow> shadows;
    final Border? border;

    switch (widget.variant) {
      case AppButtonVariant.primary:
        bgColor = !enabled
            ? AppTheme.surfaceElevated
            : (hovered ? AppTheme.accentHover : AppTheme.accent);
        textStyle = AppTheme.primaryButtonTextStyle.copyWith(
          fontSize: _fontSize,
          height: 1.0,
          color: enabled ? AppTheme.cardBackBase : AppTheme.textDisabled,
        );
        shadows = enabled ? AppTheme.primaryButtonShadows : const [];
        border = null;
      case AppButtonVariant.secondary:
        bgColor = hovered ? AppTheme.secondaryButtonHover : AppTheme.transparent;
        textStyle = AppTheme.secondaryButtonTextStyle.copyWith(
          fontSize: _fontSize,
          height: 1.0,
          color: !enabled
              ? AppTheme.textDisabled
              : (hovered ? AppTheme.accent : AppTheme.textPrimary),
        );
        shadows = const [];
        border = null;
      case AppButtonVariant.subtle:
        bgColor = !enabled
            ? AppTheme.slotRecessedFill
            : (hovered ? AppTheme.accent : AppTheme.glassFill);
        textStyle = AppTheme.buttonTextStyle.copyWith(
          fontSize: _fontSize,
          height: 1.0,
          color: !enabled
              ? AppTheme.textDisabled
              : (hovered ? AppTheme.cardBackBase : AppTheme.textPrimary),
        );
        shadows = enabled && hovered
            ? AppTheme.slotOccupiedShadows
            : const [];
        border = Border.all(
          color: !enabled
              ? AppTheme.choiceChipBorder
              : (hovered ? AppTheme.accent : AppTheme.glassHighlight),
        );
    }

    final liftY = hovered && widget.variant == AppButtonVariant.primary
        ? -2.0
        : 0.0;
    final iconSize = widget.size == AppButtonSize.small ? 16.0 : 18.0;

    final contentRow = Row(
      mainAxisSize: widget.width == null ? MainAxisSize.min : MainAxisSize.max,
      mainAxisAlignment: widget.alignment == Alignment.centerLeft
          ? MainAxisAlignment.start
          : MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (widget.variant == AppButtonVariant.secondary) ...[
          AnimatedContainer(
            duration: AnimationConfig.hoverDuration,
            curve: AnimationConfig.curve,
            width: 4,
            height: hovered ? 18 : 0,
            margin: EdgeInsets.only(right: hovered ? AppTheme.spaceSm + 2 : 0),
            decoration: BoxDecoration(
              color: AppTheme.accent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
        if (widget.leadingIcon != null) ...[
          Icon(
            widget.leadingIcon,
            size: iconSize,
            color: textStyle.color,
          ),
          const SizedBox(width: AppTheme.spaceSm),
        ],
        Text(widget.label, style: textStyle),
      ],
    );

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
          height: _resolvedHeight,
          padding: EdgeInsets.symmetric(horizontal: _horizontalPadding),
          transformAlignment: Alignment.center,
          transform: Matrix4.translationValues(0.0, liftY, 0.0),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
            border: border,
            boxShadow: shadows,
          ),
          alignment: widget.width != null ? widget.alignment : null,
          child: widget.width == null
              ? Center(widthFactor: 1.0, child: contentRow)
              : contentRow,
        ),
      ),
    );
  }
}
