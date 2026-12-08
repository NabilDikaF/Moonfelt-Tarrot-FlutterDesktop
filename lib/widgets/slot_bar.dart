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
    this.hideChrome = false,
  });

  final int targetCount;
  final int pickedCount;
  final List<GlobalKey> slotKeys;
  final Set<int> incomingSlotIndices;
  final bool isInputLocked;
  final VoidCallback onPickRandom;
  final ImageProvider? backImageProvider;
  final bool hideChrome;

  @override
  Widget build(BuildContext context) {
    final isFull = pickedCount >= targetCount;
    final canPickRandom = !isFull && !isInputLocked && !hideChrome;

    return Container(
      decoration: const BoxDecoration(
        // Transisi gradasi lembut dari meja felt menuju area bar slot bawah.
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppTheme.transparent, AppTheme.slotBarTopFade],
          stops: [0.0, 0.28],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(
        AppTheme.tableCornerClearance,
        AppTheme.slotBarTopFadeHeight,
        AppTheme.tableCornerClearance,
        AppTheme.spaceMd,
      ),
      child: GlassPanel(
        fillColor: AppTheme.slotBarGlassFill,
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.spaceLg,
          vertical: AppTheme.spaceSm + 2,
        ),
        child: Row(
          children: [
            AnimatedOpacity(
              key: const Key('slotbar_counter_opacity'),
              opacity: hideChrome ? 0.0 : 1.0,
              duration: AnimationConfig.captionFadeDuration,
              curve: AnimationConfig.curve,
              child: Text(
                '$pickedCount / $targetCount',
                style: AppTheme.counterStyle,
              ),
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
                          index: i,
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
            IgnorePointer(
              ignoring: hideChrome,
              child: AnimatedOpacity(
                key: const Key('slotbar_random_opacity'),
                opacity: hideChrome ? 0.0 : 1.0,
                duration: AnimationConfig.captionFadeDuration,
                curve: AnimationConfig.curve,
                child: AppButton(
                  key: const Key('slotbar_pick_random_button'),
                  label: 'Pilih Acak',
                  variant: AppButtonVariant.subtle,
                  size: AppButtonSize.small,
                  onPressed: canPickRandom ? onPickRandom : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlotBox extends StatelessWidget {
  const _SlotBox({
    required this.index,
    required this.slotKey,
    required this.isOccupied,
    this.backImageProvider,
  });

  final int index;
  final GlobalKey? slotKey;
  final bool isOccupied;
  final ImageProvider? backImageProvider;

  static const double _slotHeight = AppTheme.slotCardHeight;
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
        color: AppTheme.slotPocketFill,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: isOccupied
            ? null
            : Border.all(color: AppTheme.slotPocketBorder),
        // Slot cekung gelap dengan angka urutan samar; menyala emas tipis saat terisi.
        gradient: isOccupied
            ? null
            : const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppTheme.slotRecessedDeep, AppTheme.slotPocketFill],
              ),
        boxShadow: isOccupied ? AppTheme.slotOccupiedShadows : const [],
      ),
      child: isOccupied
          ? TarotCardView(
              isFaceUp: false,
              backImageProvider: backImageProvider,
              backCacheWidth: 100,
              elevation: 0.25,
            )
          : Center(
              child: Text(
                '${index + 1}',
                style: AppTheme.slotNumberStyle,
              ),
            ),
    );
  }
}
