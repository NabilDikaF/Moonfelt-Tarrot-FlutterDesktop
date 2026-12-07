import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../config/animation_config.dart';
import '../config/app_constants.dart';
import '../config/app_theme.dart';
import '../config/debug_flags.dart';
import '../models/card_meaning.dart';
import '../models/drawn_card.dart';
import '../models/tarot_card.dart';
import 'meaning_panel.dart';
import 'tarot_card_view.dart';

/// Tampilan kartu terpilih pada fase `focusing` dan `revealing`.
/// Mode arti OFF (atau belum ada kartu terbuka): deret kartu besar di tengah.
/// Mode arti ON setelah kartu pertama dibuka: kartu aktif besar di kiri,
/// `MeaningPanel` di kanan, dan deret kartu mini di bawah.
class FocusedCardsView extends StatefulWidget {
  const FocusedCardsView({
    super.key,
    required this.pickedCards,
    required this.revealedSlotIndices,
    required this.flipCompletedSlots,
    required this.showCardName,
    required this.isFocusing,
    required this.onFocusComplete,
    this.showMeaning = false,
    this.language = AppConstants.defaultLanguage,
    this.activeSlotIndex,
    this.lastRevealedSlotIndex,
    this.onCardTap,
    this.onSelectActiveCard,
    this.onCardFlipComplete,
    this.backImageProvider,
    this.cardNameResolver,
    this.meaningResolver,
    this.topInset = 0.0,
    this.meaningScrollController,
  });

  final List<DrawnCard> pickedCards;
  final Set<int> revealedSlotIndices;
  final Set<int> flipCompletedSlots;
  final bool showCardName;
  final bool isFocusing;
  final VoidCallback onFocusComplete;
  final bool showMeaning;
  final String language;
  final int? activeSlotIndex;
  final int? lastRevealedSlotIndex;
  final ValueChanged<int>? onCardTap;
  final ValueChanged<int>? onSelectActiveCard;
  final ValueChanged<int>? onCardFlipComplete;
  final ImageProvider? backImageProvider;
  final String Function(TarotCard card)? cardNameResolver;
  final CardMeaning? Function(TarotCard card)? meaningResolver;
  final double topInset;
  final ScrollController? meaningScrollController;

  @override
  State<FocusedCardsView> createState() => _FocusedCardsViewState();
}

class _FocusedCardsViewState extends State<FocusedCardsView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _focusController;
  late final Animation<double> _curvedFocus;
  bool _reportedFocusComplete = false;
  bool _hasEnteredSplit = false;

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
    _syncSplitFlag();
  }

  void _syncSplitFlag() {
    if (!widget.showMeaning ||
        widget.revealedSlotIndices.isEmpty ||
        widget.isFocusing) {
      _hasEnteredSplit = false;
      return;
    }
    if (!_hasEnteredSplit && widget.flipCompletedSlots.isNotEmpty) {
      _hasEnteredSplit = true;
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
    _syncSplitFlag();
  }

  @override
  void dispose() {
    _focusController.removeStatusListener(_handleStatus);
    _focusController.dispose();
    super.dispose();
  }

  String _resolveCardName(TarotCard card) =>
      widget.cardNameResolver?.call(card) ?? card.nameEn;

  int get _effectiveActiveSlot {
    final active = widget.activeSlotIndex;
    if (active != null && widget.revealedSlotIndices.contains(active)) {
      return active;
    }
    final last = widget.lastRevealedSlotIndex;
    if (last != null && widget.revealedSlotIndices.contains(last)) {
      return last;
    }
    if (widget.revealedSlotIndices.isNotEmpty) {
      return widget.revealedSlotIndices.last;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.pickedCards.length;
    if (count == 0) {
      return const SizedBox.shrink();
    }

    final shouldShowSplit = _hasEnteredSplit &&
        widget.showMeaning &&
        !widget.isFocusing &&
        widget.revealedSlotIndices.isNotEmpty;

    return Padding(
      padding: EdgeInsets.only(top: widget.topInset),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return AnimatedBuilder(
            animation: _curvedFocus,
            builder: (context, child) {
              final t = _curvedFocus.value;
              final scale =
                  AnimationConfig.focusStartScale +
                  (1.0 - AnimationConfig.focusStartScale) * t;
              final offsetY = (1.0 - t) * AnimationConfig.focusStartOffsetY;

              final transformed = Transform.translate(
                offset: Offset(0, offsetY),
                child: Transform.scale(scale: scale, child: child),
              );
              // TODO(remove): Bypass Opacity saat NO_FADE_SPLIT=true untuk lokalisasi log Impeller.
              if (!DebugFlags.noFadeSplit && !shouldShowSplit && t < 1.0) {
                return Opacity(opacity: t, child: transformed);
              }
              return transformed;
            },
            child: shouldShowSplit
                ? _SplitMeaningLayout(
                    key: const ValueKey('focus_split_layout'),
                    constraints: constraints,
                    pickedCards: widget.pickedCards,
                    revealedSlotIndices: widget.revealedSlotIndices,
                    flipCompletedSlots: widget.flipCompletedSlots,
                    activeSlotIndex: _effectiveActiveSlot,
                    language: widget.language,
                    backImageProvider: widget.backImageProvider,
                    cardNameResolver: _resolveCardName,
                    meaningResolver: widget.meaningResolver,
                    onCardTap: widget.onCardTap,
                    onSelectActiveCard: widget.onSelectActiveCard,
                    onCardFlipComplete: widget.onCardFlipComplete,
                    meaningScrollController: widget.meaningScrollController,
                  )
                : _buildRowLayout(constraints, count),
          );
        },
      ),
    );
  }

  Widget _buildRowLayout(BoxConstraints constraints, int count) {
    final vMargin = math.max(16.0, constraints.maxHeight * 0.028);
    const outerPadding = AppTheme.spaceLg;
    final spacing = count >= 6 ? AppTheme.spaceSm + 2 : AppTheme.spaceMd;
    const captionHeight =
        AppTheme.cardCaptionBlockHeight + AppTheme.spaceSm;

    final availW = math.max(240.0, constraints.maxWidth - outerPadding * 2);
    final availH = math.max(
      180.0,
      constraints.maxHeight - vMargin * 2 - captionHeight,
    );

    final maxCardWidthByRow = (availW - spacing * (count - 1)) / count;
    final maxCardWidthByHeight = availH * 0.82 * AppConstants.cardAspectRatio;
    final cardWidth = math.min(
      AppTheme.focusMaxCardWidth,
      math.min(maxCardWidthByRow, maxCardWidthByHeight),
    );
    final frontCacheWidth = (cardWidth * 2).round().clamp(200, 480);

    return Center(
      key: const ValueKey('focus_row_layout'),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: outerPadding,
          vertical: vMargin,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < count; i++) ...[
              if (i > 0) SizedBox(width: spacing),
              _FocusedCardSlot(
                drawnCard: widget.pickedCards[i],
                cardWidth: cardWidth,
                frontCacheWidth: frontCacheWidth,
                isFaceUp: widget.revealedSlotIndices.contains(i),
                language: widget.language,
                showCaption:
                    !widget.showMeaning &&
                    widget.showCardName &&
                    widget.flipCompletedSlots.contains(i),
                canTap:
                    !widget.isFocusing &&
                    !widget.revealedSlotIndices.contains(i),
                backImageProvider: widget.backImageProvider,
                displayName: _resolveCardName(widget.pickedCards[i].card),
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
    );
  }
}

class _SplitMeaningLayout extends StatefulWidget {
  const _SplitMeaningLayout({
    super.key,
    required this.constraints,
    required this.pickedCards,
    required this.revealedSlotIndices,
    required this.flipCompletedSlots,
    required this.activeSlotIndex,
    required this.language,
    required this.cardNameResolver,
    this.backImageProvider,
    this.meaningResolver,
    this.onCardTap,
    this.onSelectActiveCard,
    this.onCardFlipComplete,
    this.meaningScrollController,
  });

  final BoxConstraints constraints;
  final List<DrawnCard> pickedCards;
  final Set<int> revealedSlotIndices;
  final Set<int> flipCompletedSlots;
  final int activeSlotIndex;
  final String language;
  final String Function(TarotCard card) cardNameResolver;
  final ImageProvider? backImageProvider;
  final CardMeaning? Function(TarotCard card)? meaningResolver;
  final ValueChanged<int>? onCardTap;
  final ValueChanged<int>? onSelectActiveCard;
  final ValueChanged<int>? onCardFlipComplete;
  final ScrollController? meaningScrollController;

  @override
  State<_SplitMeaningLayout> createState() => _SplitMeaningLayoutState();
}

class _SplitMeaningLayoutState extends State<_SplitMeaningLayout>
    with SingleTickerProviderStateMixin {
  late final AnimationController _panelRevealController;
  late final Animation<double> _curvedPanelReveal;
  late bool _activeIsFreshFlip;
  late int _displayedMeaningSlot;
  int? _pendingMeaningSlot;

  @override
  void initState() {
    super.initState();
    _panelRevealController = AnimationController(
      vsync: this,
      duration: AnimationConfig.meaningPanelFadeInDuration,
    );
    _curvedPanelReveal = CurvedAnimation(
      parent: _panelRevealController,
      curve: AnimationConfig.curve,
    );
    _panelRevealController.addStatusListener(_handleRevealStatus);

    final initialSlot = widget.activeSlotIndex;
    _activeIsFreshFlip = !widget.flipCompletedSlots.contains(initialSlot);
    _displayedMeaningSlot = initialSlot;
    _panelRevealController.value = _activeIsFreshFlip ? 0.0 : 1.0;
  }

  void _handleRevealStatus(AnimationStatus status) {
    if (!mounted) return;
    if (status == AnimationStatus.dismissed && _pendingMeaningSlot != null) {
      final nextSlot = _pendingMeaningSlot!;
      _pendingMeaningSlot = null;
      setState(() {
        _displayedMeaningSlot = nextSlot;
      });
      _panelRevealController.duration =
          AnimationConfig.meaningPanelFadeInDuration;
      _panelRevealController.forward(from: 0.0);
    }
  }

  @override
  void didUpdateWidget(covariant _SplitMeaningLayout oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.activeSlotIndex != oldWidget.activeSlotIndex) {
      final newSlot = widget.activeSlotIndex;
      if (!widget.flipCompletedSlots.contains(newSlot)) {
        _activeIsFreshFlip = true;
        _pendingMeaningSlot = null;
        _panelRevealController.duration =
            AnimationConfig.meaningPanelFadeOutDuration;
        if (_panelRevealController.value > 0.0) {
          _panelRevealController.reverse();
        }
      } else {
        _activeIsFreshFlip = false;
        if (_displayedMeaningSlot == newSlot && _pendingMeaningSlot == null) {
          if (_panelRevealController.value < 1.0 &&
              !_panelRevealController.isAnimating) {
            _panelRevealController.duration =
                AnimationConfig.meaningPanelFadeInDuration;
            _panelRevealController.forward(from: _panelRevealController.value);
          }
        } else {
          _pendingMeaningSlot = newSlot;
          if (_panelRevealController.value == 0.0) {
            _displayedMeaningSlot = newSlot;
            _pendingMeaningSlot = null;
            _panelRevealController.duration =
                AnimationConfig.meaningPanelFadeInDuration;
            _panelRevealController.forward(from: 0.0);
          } else {
            _panelRevealController.duration =
                AnimationConfig.meaningPanelFadeOutDuration;
            _panelRevealController.reverse();
          }
        }
      }
    }
  }

  @override
  void dispose() {
    _panelRevealController.removeStatusListener(_handleRevealStatus);
    _panelRevealController.dispose();
    super.dispose();
  }

  void _handleActiveMidpoint(int slot) {
    if (!mounted || slot != widget.activeSlotIndex) return;
    _pendingMeaningSlot = null;
    setState(() {
      _displayedMeaningSlot = slot;
    });
    _panelRevealController.duration =
        AnimationConfig.meaningPanelFadeInDuration;
    _panelRevealController.forward(from: 0.0);
  }

  void _handleActiveFlipComplete(int slot) {
    widget.onCardFlipComplete?.call(slot);
    if (!mounted || slot != widget.activeSlotIndex) return;
    _pendingMeaningSlot = null;
    if (_displayedMeaningSlot != slot) {
      setState(() {
        _displayedMeaningSlot = slot;
      });
    }
    if (_panelRevealController.value < 1.0 &&
        !_panelRevealController.isAnimating) {
      _panelRevealController.duration =
          AnimationConfig.meaningPanelFadeInDuration;
      _panelRevealController.forward(from: _panelRevealController.value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.pickedCards.length;
    final activeSlot = widget.activeSlotIndex.clamp(0, count - 1);
    final meaningSlot = _displayedMeaningSlot.clamp(0, count - 1);

    final vMargin = math.max(16.0, widget.constraints.maxHeight * 0.024);
    final contentBudget = math.max(240.0, widget.constraints.maxHeight - vMargin * 3);
    final miniStripHeight = (contentBudget * 0.175).clamp(92.0, 160.0);
    final topAreaHeight = math.max(160.0, contentBudget - miniStripHeight);

    final availW = math.max(
      320.0,
      widget.constraints.maxWidth - AppTheme.tableCornerClearance * 2,
    );
    final gapX = (availW * 0.035).clamp(24.0, 48.0);
    final activeCardHeight = math.min(topAreaHeight * 0.90, 540.0);
    final activeCardWidth = math.min(
      activeCardHeight * AppConstants.cardAspectRatio,
      availW * 0.34,
    );
    final panelWidth = math.min(
      availW - activeCardWidth - gapX,
      (widget.constraints.maxWidth * 0.54).clamp(560.0, 780.0),
    );
    final activeFrontCacheW = (activeCardWidth * 2).round().clamp(240, 640);

    final miniSpacing = count >= 6 ? 12.0 : 14.0;
    final miniCardHeight = math.max(
      68.0,
      miniStripHeight - AnimationConfig.miniCardActiveLiftPx - 8.0,
    );
    final miniCardWidth = math.min(
      miniCardHeight * AppConstants.cardAspectRatio,
      (availW - miniSpacing * math.max(0, count - 1)) / count,
    );
    final miniCacheW = (miniCardWidth * 2).round().clamp(100, 240);

    final activeDrawn = widget.pickedCards[activeSlot];
    final activeCard = activeDrawn.card;
    final displayedDrawn = widget.pickedCards[meaningSlot];
    final displayedCard = displayedDrawn.card;

    final activeOpenCard = TarotCardView(
      key: ValueKey('active_open_$activeSlot'),
      card: activeCard,
      isFaceUp: true,
      isReversed: activeDrawn.reversed,
      flipFromBackOnMount: false,
      backImageProvider: widget.backImageProvider,
      frontCacheWidth: activeFrontCacheW,
      backCacheWidth: activeFrontCacheW,
      elevation: 0.65,
    );

    final Widget largeCardChild = _activeIsFreshFlip
        ? TarotCardView(
            key: ValueKey('active_flip_$activeSlot'),
            card: activeCard,
            isFaceUp: true,
            isReversed: activeDrawn.reversed,
            flipFromBackOnMount: true,
            backImageProvider: widget.backImageProvider,
            frontCacheWidth: activeFrontCacheW,
            backCacheWidth: activeFrontCacheW,
            elevation: 0.65,
            onFlipMidpoint: () => _handleActiveMidpoint(activeSlot),
            onFlipComplete: () => _handleActiveFlipComplete(activeSlot),
          )
        : (DebugFlags.noFadeCard
              // TODO(remove): Ganti kartu aktif besar instan saat NO_FADE_CARD=true.
              ? activeOpenCard
              : AnimatedSwitcher(
                  duration: AnimationConfig.cardCrossFadeDuration,
                  switchInCurve: AnimationConfig.curve,
                  switchOutCurve: AnimationConfig.curve,
                  child: activeOpenCard,
                ));

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppTheme.tableCornerClearance,
        vertical: vMargin,
      ),
      child: Column(
        children: [
          SizedBox(
            height: topAreaHeight,
            child: Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: activeCardWidth,
                    child: Center(child: largeCardChild),
                  ),
                  SizedBox(width: gapX),
                  SizedBox(
                    width: panelWidth,
                    child: AnimatedBuilder(
                      animation: _curvedPanelReveal,
                      builder: (context, _) {
                        final t = _curvedPanelReveal.value;
                        final offsetX = _activeIsFreshFlip
                            ? (1.0 - t) * AnimationConfig.meaningPanelSlideOffsetX
                            : 0.0;
                        return MeaningPanel(
                          key: const Key('active_meaning_panel'),
                          card: displayedCard,
                          displayName: widget.cardNameResolver(displayedCard),
                          cardPosition: meaningSlot + 1,
                          totalCards: count,
                          isReversed: displayedDrawn.reversed,
                          language: widget.language,
                          meaning: widget.meaningResolver?.call(displayedCard),
                          maxHeight: topAreaHeight,
                          scrollController: widget.meaningScrollController,
                          contentAlpha: DebugFlags.noFadeSplit ? 1.0 : t,
                          contentOffsetX: DebugFlags.noFadeSplit ? 0.0 : offsetX,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: vMargin),
          SizedBox(
            key: const Key('split_mini_strip'),
            height: miniStripHeight,
            child: Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < count; i++) ...[
                    if (i > 0) SizedBox(width: miniSpacing),
                    _MiniStripCard(
                      key: ValueKey('mini_card_$i'),
                      card: widget.pickedCards[i].card,
                      width: miniCardWidth,
                      cacheWidth: miniCacheW,
                      isFaceUp: widget.revealedSlotIndices.contains(i),
                      isReversed: widget.pickedCards[i].reversed,
                      isActive: i == activeSlot,
                      backImageProvider: widget.backImageProvider,
                      onTap: () {
                        if (widget.revealedSlotIndices.contains(i)) {
                          widget.onSelectActiveCard?.call(i);
                        } else {
                          widget.onCardTap?.call(i);
                        }
                      },
                      onFlipComplete: i == activeSlot
                          ? null
                          : () {
                              if (!widget.flipCompletedSlots.contains(i)) {
                                widget.onCardFlipComplete?.call(i);
                              }
                            },
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStripCard extends StatelessWidget {
  const _MiniStripCard({
    super.key,
    required this.card,
    required this.width,
    required this.cacheWidth,
    required this.isFaceUp,
    this.isReversed = false,
    required this.isActive,
    required this.onTap,
    this.onFlipComplete,
    this.backImageProvider,
  });

  final TarotCard card;
  final double width;
  final int cacheWidth;
  final bool isFaceUp;
  final bool isReversed;
  final bool isActive;
  final VoidCallback onTap;
  final VoidCallback? onFlipComplete;
  final ImageProvider? backImageProvider;

  @override
  Widget build(BuildContext context) {
    final liftY = isActive ? -AnimationConfig.miniCardActiveLiftPx : 0.0;
    final miniCardChild = MouseRegion(
      cursor: SystemMouseCursors.click,
      child: TarotCardView(
        card: card,
        isFaceUp: isFaceUp,
        isReversed: isReversed,
        isHighlighted: isActive,
        backImageProvider: backImageProvider,
        frontCacheWidth: cacheWidth,
        backCacheWidth: cacheWidth,
        elevation: isActive ? 0.45 : 0.15,
        onTap: onTap,
        onFlipComplete: onFlipComplete,
      ),
    );

    // TODO(remove): _MiniStripCard tidak memiliki Opacity; bypass AnimatedContainer lift saat NO_FADE_MINI=true.
    if (DebugFlags.noFadeMini) {
      return Container(
        transform: Matrix4.translationValues(0.0, liftY, 0.0),
        width: width,
        child: miniCardChild,
      );
    }

    return AnimatedContainer(
      duration: AnimationConfig.hoverDuration,
      curve: AnimationConfig.curve,
      transform: Matrix4.translationValues(0.0, liftY, 0.0),
      width: width,
      child: miniCardChild,
    );
  }
}

class _FocusedCardSlot extends StatelessWidget {
  const _FocusedCardSlot({
    required this.drawnCard,
    required this.cardWidth,
    required this.frontCacheWidth,
    required this.isFaceUp,
    this.language = AppConstants.defaultLanguage,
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
  final String language;
  final bool showCaption;
  final bool canTap;
  final VoidCallback? onTap;
  final VoidCallback? onFlipComplete;
  final String displayName;
  final ImageProvider? backImageProvider;

  @override
  Widget build(BuildContext context) {
    final reversedTag = drawnCard.reversed
        ? '(${AppConstants.reversedLabelForLanguage(language).toUpperCase()})'
        : null;

    final captionAlign = Align(
      alignment: Alignment.topCenter,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            displayName.toUpperCase(),
            style: AppTheme.cardCaptionStyle,
            textAlign: TextAlign.center,
            maxLines: 2,
            softWrap: true,
          ),
          if (reversedTag != null) ...[
            const SizedBox(height: AppTheme.cardCaptionOrientationGap),
            Text(
              reversedTag,
              style: AppTheme.cardCaptionReversedStyle,
              textAlign: TextAlign.center,
              maxLines: 1,
              softWrap: false,
            ),
          ],
        ],
      ),
    );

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
              isReversed: drawnCard.reversed,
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
            height: AppTheme.cardCaptionBlockHeight,
            child: DebugFlags.noFadeSplit
                // TODO(remove): Bypass AnimatedOpacity caption saat NO_FADE_SPLIT=true.
                ? (showCaption ? captionAlign : const SizedBox.shrink())
                : AnimatedOpacity(
                    opacity: showCaption ? 1.0 : 0.0,
                    duration: AnimationConfig.captionFadeDuration,
                    curve: AnimationConfig.curve,
                    child: captionAlign,
                  ),
          ),
        ],
      ),
    );
  }
}
