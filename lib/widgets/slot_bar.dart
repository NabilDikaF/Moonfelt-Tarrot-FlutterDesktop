import 'package:material_ui/material_ui.dart';

import '../config/animation_config.dart';
import '../config/app_constants.dart';
import '../config/app_theme.dart';
import 'app_button.dart';
import 'glass_panel.dart';
import 'tarot_card_view.dart';

/// Baki kaca tetap di bawah meja berisi N slot cekung, penghitung "n / N",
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

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.spaceLg,
        AppTheme.spaceSm,
        AppTheme.spaceLg,
        AppTheme.spaceMd,
      ),
      child: GlassPanel(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.spaceLg,
          vertical: AppTheme.spaceMd,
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
                        if (i > 0) const SizedBox(width: AppTheme.spaceSm + 2),
                        _SlotBox(
                          slotKey: i < slotKeys.length ? slotKeys[i] : null,
                          isOccupied:
                              i < pickedCount &&
                              !incomingSlotIndices.contains(i),
                          backImageProvider: backImageProvider,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppTheme.spaceLg),
            AppButton(
              label: 'Pilih Acak',
              variant: AppButtonVariant.subtle,
              onPressed: canPickRandom ? onPickRandom : null,
            ),
          ],
        ),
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
    return AnimatedContainer(
      key: slotKey,
      duration: AnimationConfig.slotGlowDuration,
      curve: AnimationConfig.curve,
      width: _slotWidth,
      height: _slotHeight,
      decoration: BoxDecoration(
        color: AppTheme.slotRecessedFill,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        // Slot cekung gelap; menyala emas tipis ketika terisi kartu.
        gradient: isOccupied
            ? null
            : const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppTheme.slotRecessedDeep, AppTheme.slotRecessedFill],
              ),
        boxShadow: isOccupied ? AppTheme.slotOccupiedShadows : const [],
      ),
      child: isOccupied
          ? TarotCardView(
              isFaceUp: false,
              backImageProvider: backImageProvider,
              backCacheWidth: 120,
              elevation: 0.25,
            )
          : null,
    );
  }
}
