import 'package:material_ui/material_ui.dart';

import '../config/animation_config.dart';
import '../config/app_constants.dart';
import '../config/app_theme.dart';
import 'tarot_card_view.dart';

/// Bar slot tetap di bawah meja berisi N slot pilihan, penghitung "n / N",
/// dan tombol "Pilih Acak". Tidak ikut scroll bersama grid kartu.
class SlotBar extends StatelessWidget {
  const SlotBar({
    super.key,
    required this.targetCount,
    required this.pickedCount,
    required this.slotKeys,
    required this.incomingSlotIndices,
    required this.isInputLocked,
    required this.onPickRandom,
    this.backImageProvider,
  });

  final int targetCount;
  final int pickedCount;
  final List<GlobalKey> slotKeys;
  final Set<int> incomingSlotIndices;
  final bool isInputLocked;
  final VoidCallback onPickRandom;
  final ImageProvider? backImageProvider;

  @override
  Widget build(BuildContext context) {
    final isFull = pickedCount >= targetCount;
    final canPickRandom = !isFull && !isInputLocked;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceLg,
        vertical: AppTheme.spaceMd,
      ),
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        border: Border(
          top: BorderSide(color: AppTheme.accentMuted, width: 1.0),
        ),
      ),
      child: Row(
        children: [
          Text(
            '$pickedCount / $targetCount',
            style: AppTheme.counterStyle,
          ),
          const SizedBox(width: AppTheme.spaceLg),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < targetCount; i++) ...[
                      if (i > 0) const SizedBox(width: AppTheme.spaceSm),
                      _SlotBox(
                        slotKey: i < slotKeys.length ? slotKeys[i] : null,
                        isOccupied:
                            i < pickedCount && !incomingSlotIndices.contains(i),
                        backImageProvider: backImageProvider,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: AppTheme.spaceLg),
          _RandomPickButton(
            enabled: canPickRandom,
            onPressed: onPickRandom,
          ),
        ],
      ),
    );
  }
}

class _SlotBox extends StatelessWidget {
  const _SlotBox({
    required this.slotKey,
    required this.isOccupied,
    this.backImageProvider,
  });

  final GlobalKey? slotKey;
  final bool isOccupied;
  final ImageProvider? backImageProvider;

  static const double _slotHeight = 76.0;
  static const double _slotWidth = _slotHeight * AppConstants.cardAspectRatio;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: slotKey,
      width: _slotWidth,
      height: _slotHeight,
      child: isOccupied
          ? TarotCardView(
              isFaceUp: false,
              backImageProvider: backImageProvider,
              backCacheWidth: 120,
            )
          : DecoratedBox(
              decoration: BoxDecoration(
                color: AppTheme.silhouetteFill,
                borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                border: Border.all(
                  color: AppTheme.accentMuted,
                  width: 1.2,
                ),
              ),
            ),
    );
  }
}

class _RandomPickButton extends StatefulWidget {
  const _RandomPickButton({
    required this.enabled,
    required this.onPressed,
  });

  final bool enabled;
  final VoidCallback onPressed;

  @override
  State<_RandomPickButton> createState() => _RandomPickButtonState();
}

class _RandomPickButtonState extends State<_RandomPickButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.enabled;
    return MouseRegion(
      cursor: active ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: active ? widget.onPressed : null,
        child: AnimatedContainer(
          duration: AnimationConfig.hoverDuration,
          curve: AnimationConfig.curve,
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.spaceMd,
            vertical: AppTheme.spaceSm + 2,
          ),
          decoration: BoxDecoration(
            color: !active
                ? AppTheme.surfaceElevated
                : (_hovered ? AppTheme.accent : AppTheme.surfaceElevated),
            borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
            border: Border.all(
              color: active ? AppTheme.accent : AppTheme.textDisabled,
              width: 1.2,
            ),
          ),
          child: Text(
            'Pilih Acak',
            style: AppTheme.buttonTextStyle.copyWith(
              color: !active
                  ? AppTheme.textDisabled
                  : (_hovered ? AppTheme.cardBackBase : AppTheme.textPrimary),
            ),
          ),
        ),
      ),
    );
  }
}
