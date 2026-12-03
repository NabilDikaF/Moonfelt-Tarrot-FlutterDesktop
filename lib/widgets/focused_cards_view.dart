import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../config/animation_config.dart';
import '../config/app_constants.dart';
import '../config/app_theme.dart';
import '../models/drawn_card.dart';
import '../models/tarot_card.dart';
import 'tarot_card_view.dart';

/// Tampilan kartu terpilih yang membesar dan berjejer di tengah layar
/// pada fase `focusing` dan `revealing`.
class FocusedCardsView extends StatefulWidget {
  const FocusedCardsView({
    super.key,
    required this.pickedCards,
    required this.revealedSlotIndices,
    required this.flipCompletedSlots,
    required this.showCardName,
    required this.isFocusing,
    required this.onFocusComplete,
    this.onCardTap,
    this.onCardFlipComplete,
    this.backImageProvider,
    this.cardNameResolver,
  });

  final List<DrawnCard> pickedCards;
  final Set<int> revealedSlotIndices;
  final Set<int> flipCompletedSlots;
  final bool showCardName;
  final bool isFocusing;
  final VoidCallback onFocusComplete;
  final ValueChanged<int>? onCardTap;
  final ValueChanged<int>? onCardFlipComplete;
  final ImageProvider? backImageProvider;
  final String Function(TarotCard card)? cardNameResolver;

  @override
  State<FocusedCardsView> createState() => _FocusedCardsViewState();
}

class _FocusedCardsViewState extends State<FocusedCardsView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _focusController;
  late final Animation<double> _curvedFocus;
  bool _reportedFocusComplete = false;

  @override
  void initState() {
    super.initState();
    _focusController = AnimationController(
      vsync: this,
      duration: AnimationConfig.focusDuration,
      value: widget.isFocusing ? 0.0 : 1.0,
    );
    _curvedFocus = CurvedAnimation(
      parent: _focusController,
      curve: AnimationConfig.curve,
    );
    _focusController.addStatusListener(_handleStatus);
    if (widget.isFocusing) {
      _focusController.forward();
    }
  }

  void _handleStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed &&
        widget.isFocusing &&
        !_reportedFocusComplete) {
      _reportedFocusComplete = true;
      widget.onFocusComplete();
    }
  }

  @override
  void didUpdateWidget(covariant FocusedCardsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isFocusing && !oldWidget.isFocusing) {
      _reportedFocusComplete = false;
      _focusController
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _focusController.removeStatusListener(_handleStatus);
    _focusController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.pickedCards.length;
    if (count == 0) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const outerPadding = AppTheme.spaceLg;
        final spacing = count >= 6 ? AppTheme.spaceSm + 2 : AppTheme.spaceMd;
        const captionHeight = 48.0;

        final availW = math.max(240.0, constraints.maxWidth - outerPadding * 2);
        final availH = math.max(
          200.0,
          constraints.maxHeight - outerPadding * 2 - captionHeight,
        );

        final maxCardWidthByRow =
            (availW - spacing * (count - 1)) / count;
        final maxCardWidthByHeight =
            availH * 0.78 * AppConstants.cardAspectRatio;
        final cardWidth = math.min(
          AppTheme.focusMaxCardWidth,
          math.min(maxCardWidthByRow, maxCardWidthByHeight),
        );
        final frontCacheWidth = (cardWidth * 2).round().clamp(200, 480);

        return AnimatedBuilder(
          animation: _curvedFocus,
          builder: (context, child) {
            final t = _curvedFocus.value;
            final scale =
                AnimationConfig.focusStartScale +
                (1.0 - AnimationConfig.focusStartScale) * t;
            final offsetY = (1.0 - t) * AnimationConfig.focusStartOffsetY;

            return Opacity(
              opacity: t,
              child: Transform.translate(
                offset: Offset(0, offsetY),
                child: Transform.scale(scale: scale, child: child),
              ),
            );
          },
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: outerPadding),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < count; i++) ...[
                    if (i > 0) SizedBox(width: spacing),
                    _FocusedCardSlot(
                      drawnCard: widget.pickedCards[i],
                      cardWidth: cardWidth,
                      frontCacheWidth: frontCacheWidth,
                      isFaceUp: widget.revealedSlotIndices.contains(i),
                      showCaption:
                          widget.showCardName &&
                          widget.flipCompletedSlots.contains(i),
                      canTap:
                          !widget.isFocusing &&
                          !widget.revealedSlotIndices.contains(i),
                      backImageProvider: widget.backImageProvider,
                      displayName:
                          widget.cardNameResolver?.call(
                            widget.pickedCards[i].card,
                          ) ??
                          widget.pickedCards[i].card.nameEn,
                      onTap: widget.onCardTap == null
                          ? null
                          : () => widget.onCardTap!(i),
                      onFlipComplete: widget.onCardFlipComplete == null
                          ? null
                          : () => widget.onCardFlipComplete!(i),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FocusedCardSlot extends StatelessWidget {
  const _FocusedCardSlot({
    required this.drawnCard,
    required this.cardWidth,
    required this.frontCacheWidth,
    required this.isFaceUp,
    required this.showCaption,
    required this.canTap,
    required this.onTap,
    required this.onFlipComplete,
    required this.displayName,
    this.backImageProvider,
  });

  final DrawnCard drawnCard;
  final double cardWidth;
  final int frontCacheWidth;
  final bool isFaceUp;
  final bool showCaption;
  final bool canTap;
  final VoidCallback? onTap;
  final VoidCallback? onFlipComplete;
  final String displayName;
  final ImageProvider? backImageProvider;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: cardWidth,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MouseRegion(
            cursor: canTap
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
            child: TarotCardView(
              card: drawnCard.card,
              isFaceUp: isFaceUp,
              backImageProvider: backImageProvider,
              frontCacheWidth: frontCacheWidth,
              backCacheWidth: frontCacheWidth,
              elevation: 0.45,
              onTap: canTap ? onTap : null,
              onFlipComplete: onFlipComplete,
            ),
          ),
          const SizedBox(height: AppTheme.spaceSm),
          SizedBox(
            height: 36,
            child: AnimatedOpacity(
              opacity: showCaption ? 1.0 : 0.0,
              duration: AnimationConfig.captionFadeDuration,
              curve: AnimationConfig.curve,
              child: Center(
                child: Text(
                  displayName.toUpperCase(),
                  style: AppTheme.cardCaptionStyle,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
