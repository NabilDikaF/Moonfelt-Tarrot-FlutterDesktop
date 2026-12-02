import 'package:material_ui/material_ui.dart';

import '../config/animation_config.dart';
import '../config/app_theme.dart';

/// Tombol kocok ulang berbentuk lingkaran di pojok kanan atas meja.
/// Tidak meminta fokus keyboard agar tombol Space tidak terperangkap.
class CircularReshuffleButton extends StatefulWidget {
  const CircularReshuffleButton({
    super.key,
    required this.enabled,
    required this.onPressed,
  });

  final bool enabled;
  final VoidCallback onPressed;

  @override
  State<CircularReshuffleButton> createState() =>
      _CircularReshuffleButtonState();
}

class _CircularReshuffleButtonState extends State<CircularReshuffleButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.enabled;
    final borderColor = !active
        ? AppTheme.textDisabled
        : (_hovered ? AppTheme.accent : AppTheme.accentMuted);
    final iconColor = !active
        ? AppTheme.textDisabled
        : (_hovered ? AppTheme.cardBackBase : AppTheme.accent);
    final bgColor = !active
        ? AppTheme.surface
        : (_hovered ? AppTheme.accent : AppTheme.surfaceElevated);

    return Tooltip(
      message: 'Kocok Ulang (R)',
      child: MouseRegion(
        cursor: active ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: active ? widget.onPressed : null,
          child: AnimatedContainer(
            duration: AnimationConfig.hoverDuration,
            curve: AnimationConfig.curve,
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: bgColor,
              border: Border.all(color: borderColor, width: 1.2),
              boxShadow: const [
                BoxShadow(
                  color: AppTheme.cardShadow,
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Icon(
              Icons.refresh_rounded,
              color: iconColor,
              size: 22,
            ),
          ),
        ),
      ),
    );
  }
}
