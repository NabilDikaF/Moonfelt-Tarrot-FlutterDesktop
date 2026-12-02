import 'package:material_ui/material_ui.dart';

import '../config/animation_config.dart';
import '../config/app_theme.dart';

/// Toggle kustom bergaya kapsul gelap dengan cahaya emas lembut saat aktif.
class AppToggle extends StatefulWidget {
  const AppToggle({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  State<AppToggle> createState() => _AppToggleState();
}

class _AppToggleState extends State<AppToggle> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.value;

    return Semantics(
      toggled: active,
      button: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: () => widget.onChanged(!active),
          child: AnimatedContainer(
            duration: AnimationConfig.toggleDuration,
            curve: AnimationConfig.curve,
            width: 54,
            height: 30,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              color: active ? AppTheme.accent : AppTheme.toggleTrackOff,
              border: active
                  ? null
                  : Border.all(
                      color: AppTheme.toggleBorderOff,
                      width: 1.2,
                    ),
              boxShadow: active
                  ? AppTheme.slotOccupiedShadows
                  : (_hovered
                        ? const [
                            BoxShadow(
                              color: AppTheme.cardShadow,
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            ),
                          ]
                        : const []),
            ),
            child: AnimatedAlign(
              duration: AnimationConfig.toggleDuration,
              curve: AnimationConfig.curve,
              alignment: active ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: active ? AppTheme.cardBackBase : AppTheme.textPrimary,
                  boxShadow: const [
                    BoxShadow(
                      color: AppTheme.cardShadow,
                      blurRadius: 4,
                      offset: Offset(0, 2),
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
