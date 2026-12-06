import 'package:material_ui/material_ui.dart';

import '../config/animation_config.dart';
import '../config/app_theme.dart';

/// Tombol ikon mata kecil dan tidak mencolok di pojok kanan atas meja
/// untuk menyalakan/mematikan tampilan arti kartu secara cepat.
class MeaningToggleButton extends StatefulWidget {
  const MeaningToggleButton({
    super.key,
    required this.isMeaningVisible,
    required this.onPressed,
  });

  final bool isMeaningVisible;
  final VoidCallback onPressed;

  @override
  State<MeaningToggleButton> createState() => _MeaningToggleButtonState();
}

class _MeaningToggleButtonState extends State<MeaningToggleButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.isMeaningVisible;
    final iconColor = _hovered
        ? (active ? AppTheme.cardBackBase : AppTheme.textPrimary)
        : (active ? AppTheme.accent : AppTheme.textSecondary);
    final bgColor = _hovered
        ? (active ? AppTheme.accent : AppTheme.surfaceElevated)
        : (active ? AppTheme.glassFill : AppTheme.slotRecessedFill);

    return Tooltip(
      message: active ? 'Sembunyikan Arti' : 'Tampilkan Arti',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onPressed,
          child: AnimatedContainer(
            duration: AnimationConfig.hoverDuration,
            curve: AnimationConfig.curve,
            width: AppTheme.buttonHeightSmall,
            height: AppTheme.buttonHeightSmall,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: bgColor,
              boxShadow: _hovered && active
                  ? [
                      ...AppTheme.panelShadows,
                      ...AppTheme.slotOccupiedShadows,
                    ]
                  : AppTheme.panelShadows,
            ),
            child: Icon(
              active ? Icons.visibility_rounded : Icons.visibility_off_rounded,
              color: iconColor,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }
}
