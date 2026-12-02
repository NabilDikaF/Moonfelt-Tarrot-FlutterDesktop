import 'package:material_ui/material_ui.dart';

import '../config/animation_config.dart';
import '../config/app_theme.dart';

/// Tombol menu bergaya minimalis gelap dengan garis aksen emas saat hover.
class MenuButton extends StatefulWidget {
  const MenuButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isPrimary = false,
    this.width = 240,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isPrimary;
  final double width;

  @override
  State<MenuButton> createState() => _MenuButtonState();
}

class _MenuButtonState extends State<MenuButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final borderColor = !enabled
        ? AppTheme.textDisabled
        : _hovered || widget.isPrimary
        ? AppTheme.accent
        : AppTheme.accentMuted;

    final backgroundColor = !enabled
        ? AppTheme.surface
        : widget.isPrimary
        ? (_hovered ? AppTheme.accent : AppTheme.surfaceElevated)
        : (_hovered ? AppTheme.surfaceElevated : AppTheme.surface);

    final textColor = !enabled
        ? AppTheme.textDisabled
        : widget.isPrimary && _hovered
        ? AppTheme.cardBackBase
        : AppTheme.textPrimary;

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
          padding: const EdgeInsets.symmetric(
            vertical: AppTheme.spaceMd,
            horizontal: AppTheme.spaceLg,
          ),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
            border: Border.all(color: borderColor, width: 1.2),
            boxShadow: const [
              BoxShadow(
                color: AppTheme.cardShadow,
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            widget.label,
            style: AppTheme.buttonTextStyle.copyWith(color: textColor),
          ),
        ),
      ),
    );
  }
}
