import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../config/animation_config.dart';
import '../config/app_constants.dart';
import '../config/app_theme.dart';
import '../models/drawn_card.dart';
import 'tarot_card_view.dart';

/// Menghitung jumlah kolom grid meja (10..13) berdasarkan lebar viewport.
/// Pada lebar 1280 px atau lebih, default menggunakan `AppConstants.gridTargetColumns` (13).
int calculateGridColumns(double availableWidth) {
  final int columns;
  if (availableWidth >= 1200) {
    columns = AppConstants.gridTargetColumns;
  } else if (availableWidth >= 1040) {
    columns = 12;
  } else if (availableWidth >= 900) {
    columns = 11;
  } else {
    columns = AppConstants.gridMinColumns;
  }
  return columns.clamp(
    AppConstants.gridMinColumns,
    AppConstants.gridMaxColumns,
  );
}

/// Geometri layout grid kartu agar overlay animasi sebar memakai koordinat identik.
class CardGridLayoutMetrics {
  const CardGridLayoutMetrics({
    required this.viewportWidth,
    required this.columns,
    required this.horizontalPadding,
    required this.verticalPadding,
    required this.cardSpacing,
    required this.cardWidth,
    required this.cardHeight,
    required this.cardCount,
    required this.rowCount,
  });

  final double viewportWidth;
  final int columns;
  final double horizontalPadding;
  final double verticalPadding;
  final double cardSpacing;
  final double cardWidth;
  final double cardHeight;
  final int cardCount;
  final int rowCount;

  static CardGridLayoutMetrics compute({
    required double maxWidth,
    required int cardCount,
  }) {
    final columns = calculateGridColumns(maxWidth);
    const horizontalPadding = AppTheme.tableCornerClearance;
    const verticalPadding = AppTheme.gridVerticalPadding;
    const cardSpacing = AppTheme.gridCardSpacing;
    final usableWidth = math.max(
      200.0,
      maxWidth - horizontalPadding * 2,
    );
    final cardWidth = (usableWidth - cardSpacing * (columns - 1)) / columns;
    final cardHeight = cardWidth / AppConstants.cardAspectRatio;
    final rowCount = cardCount == 0 ? 0 : (cardCount / columns).ceil();
    return CardGridLayoutMetrics(
      viewportWidth: maxWidth,
      columns: columns,
      horizontalPadding: horizontalPadding,
      verticalPadding: verticalPadding,
      cardSpacing: cardSpacing,
      cardWidth: cardWidth,
      cardHeight: cardHeight,
      cardCount: cardCount,
      rowCount: rowCount,
    );
  }

  Rect cardRectInGrid(int index, {double scrollOffset = 0.0}) {
    final row = index ~/ columns;
    final rowStart = row * columns;
    final rowEnd = math.min(rowStart + columns, cardCount);
    final itemsInRow = rowEnd - rowStart;
    final col = index - rowStart;
    final rowWidth = itemsInRow * cardWidth + (itemsInRow - 1) * cardSpacing;
    final startX = (viewportWidth - rowWidth) / 2;
    final left = startX + col * (cardWidth + cardSpacing);
    final top = verticalPadding + row * (cardHeight + cardSpacing) - scrollOffset;
    return Rect.fromLTWH(left, top, cardWidth, cardHeight);
  }

  List<int> visibleIndicesForViewportHeight(double viewportHeight) {
    final visible = <int>[];
    for (var i = 0; i < cardCount; i++) {
      final rect = cardRectInGrid(i);
      if (rect.top < viewportHeight - verticalPadding * 0.5) {
        visible.add(i);
      }
    }
    return visible;
  }
}

/// Grid lurus 78 kartu tertutup dengan scroll vertikal halus dan baris terakhir rata tengah.
class CardGrid extends StatefulWidget {
  const CardGrid({
    super.key,
    required this.deck,
    required this.tableTilts,
    required this.pickedPositions,
    required this.onCardTap,
    this.scrollController,
    this.backImageProvider,
    this.isInputLocked = false,
    this.isDealing = false,
    this.hiddenPositionsDuringDeal = const {},
  });

  final List<DrawnCard> deck;
  final List<double> tableTilts;
  final Set<int> pickedPositions;
  final void Function(int tablePosition, Rect cardGlobalRect) onCardTap;
  final ScrollController? scrollController;
  final ImageProvider? backImageProvider;
  final bool isInputLocked;
  final bool isDealing;
  final Set<int> hiddenPositionsDuringDeal;

  @override
  State<CardGrid> createState() => _CardGridState();
}

class _CardGridState extends State<CardGrid> {
  late ScrollController _scrollController;
  late bool _ownsController;
  late final ImageProvider _sharedBackProvider;
  double? _targetScrollOffset;
  int? _hoveredPosition;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.scrollController == null;
    _scrollController = widget.scrollController ?? ScrollController();
    _sharedBackProvider =
        widget.backImageProvider ?? const AssetImage(AppConstants.cardBackAsset);
  }

  @override
  void didUpdateWidget(covariant CardGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.scrollController != oldWidget.scrollController) {
      if (_ownsController) {
        _scrollController.dispose();
      }
      _ownsController = widget.scrollController == null;
      _scrollController = widget.scrollController ?? ScrollController();
      _targetScrollOffset = null;
    }
    if ((widget.isInputLocked || widget.isDealing) && _hoveredPosition != null) {
      _hoveredPosition = null;
    }
  }

  @override
  void dispose() {
    if (_ownsController) {
      _scrollController.dispose();
    }
    super.dispose();
  }

  void _handlePointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || !_scrollController.hasClients) {
      return;
    }
    final position = _scrollController.position;
    final currentTarget =
        position.isScrollingNotifier.value && _targetScrollOffset != null
        ? _targetScrollOffset!
        : position.pixels;
    final nextOffset = (currentTarget +
            event.scrollDelta.dy * AnimationConfig.scrollWheelMultiplier)
        .clamp(position.minScrollExtent, position.maxScrollExtent);

    _targetScrollOffset = nextOffset;
    _scrollController.animateTo(
      nextOffset,
      duration: AnimationConfig.scrollSmoothDuration,
      curve: AnimationConfig.curve,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final metrics = CardGridLayoutMetrics.compute(
          maxWidth: constraints.maxWidth,
          cardCount: widget.deck.length,
        );
        final columns = metrics.columns;
        final horizontalPadding = metrics.horizontalPadding;
        final verticalPadding = metrics.verticalPadding;
        final cardSpacing = metrics.cardSpacing;
        final cardWidth = metrics.cardWidth;
        final cardHeight = metrics.cardHeight;
        final rowCount = metrics.rowCount;
        final cacheWidth = (cardWidth * 2).round().clamp(120, 360);
        final effectiveInputLocked = widget.isInputLocked || widget.isDealing;

        return Listener(
          onPointerSignal: _handlePointerSignal,
          child: Scrollbar(
            controller: _scrollController,
            thumbVisibility: false,
            thickness: 6,
            radius: const Radius.circular(3),
            child: ListView.builder(
              controller: _scrollController,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                verticalPadding,
                horizontalPadding,
                verticalPadding + AppTheme.gridBottomFadeHeight,
              ),
              itemCount: rowCount,
              itemBuilder: (context, rowIndex) {
                final start = rowIndex * columns;
                final end = math.min(start + columns, widget.deck.length);

                return Padding(
                  padding: EdgeInsets.only(
                    bottom: rowIndex == rowCount - 1 ? 0 : cardSpacing,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = start; i < end; i++) ...[
                        if (i > start) SizedBox(width: cardSpacing),
                        _GridCardCell(
                          drawnCard: widget.deck[i],
                          cardWidth: cardWidth,
                          cardHeight: cardHeight,
                          tiltDeg: i < widget.tableTilts.length
                              ? widget.tableTilts[i]
                              : 0.0,
                          isPicked: widget.pickedPositions.contains(
                            widget.deck[i].tablePosition,
                          ),
                          isHiddenDuringDeal: widget.hiddenPositionsDuringDeal
                              .contains(widget.deck[i].tablePosition),
                          isHovered:
                              !effectiveInputLocked &&
                              _hoveredPosition == widget.deck[i].tablePosition,
                          isInputLocked: effectiveInputLocked,
                          backImageProvider: _sharedBackProvider,
                          backCacheWidth: cacheWidth,
                          onHoverChanged: (hovered) {
                            if (effectiveInputLocked) return;
                            setState(() {
                              _hoveredPosition = hovered
                                  ? widget.deck[i].tablePosition
                                  : (_hoveredPosition ==
                                            widget.deck[i].tablePosition
                                        ? null
                                        : _hoveredPosition);
                            });
                          },
                          onTap: (rect) {
                            if (!effectiveInputLocked) {
                              widget.onCardTap(
                                widget.deck[i].tablePosition,
                                rect,
                              );
                            }
                          },
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _GridCardCell extends StatelessWidget {
  const _GridCardCell({
    required this.drawnCard,
    required this.cardWidth,
    required this.cardHeight,
    required this.tiltDeg,
    required this.isPicked,
    required this.isHiddenDuringDeal,
    required this.isHovered,
    required this.isInputLocked,
    required this.backImageProvider,
    required this.backCacheWidth,
    required this.onHoverChanged,
    required this.onTap,
  });

  final DrawnCard drawnCard;
  final double cardWidth;
  final double cardHeight;
  final double tiltDeg;
  final bool isPicked;
  final bool isHiddenDuringDeal;
  final bool isHovered;
  final bool isInputLocked;
  final ImageProvider backImageProvider;
  final int backCacheWidth;
  final ValueChanged<bool> onHoverChanged;
  final ValueChanged<Rect> onTap;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: cardWidth,
        height: cardHeight,
        child: Visibility(
          visible: !isHiddenDuringDeal,
          maintainSize: true,
          maintainAnimation: true,
          maintainState: true,
          child: isPicked
              ? const _PickedSilhouette()
              : _InteractiveBackCard(
                  tiltDeg: tiltDeg,
                  isHovered: isHovered,
                  isInputLocked: isInputLocked,
                  backImageProvider: backImageProvider,
                  backCacheWidth: backCacheWidth,
                  onHoverChanged: onHoverChanged,
                  onTap: onTap,
                ),
        ),
      ),
    );
  }
}

class _InteractiveBackCard extends StatelessWidget {
  const _InteractiveBackCard({
    required this.tiltDeg,
    required this.isHovered,
    required this.isInputLocked,
    required this.backImageProvider,
    required this.backCacheWidth,
    required this.onHoverChanged,
    required this.onTap,
  });

  final double tiltDeg;
  final bool isHovered;
  final bool isInputLocked;
  final ImageProvider backImageProvider;
  final int backCacheWidth;
  final ValueChanged<bool> onHoverChanged;
  final ValueChanged<Rect> onTap;

  @override
  Widget build(BuildContext context) {
    final lift = isHovered ? -AnimationConfig.hoverLiftPx : 0.0;
    final scale = isHovered ? AnimationConfig.hoverScale : 1.0;
    final tiltRad = tiltDeg * (math.pi / 180.0);

    return MouseRegion(
      cursor: isInputLocked
          ? SystemMouseCursors.basic
          : SystemMouseCursors.click,
      onEnter: (_) => onHoverChanged(true),
      onExit: (_) => onHoverChanged(false),
      child: GestureDetector(
        onTap: isInputLocked
            ? null
            : () {
                final renderBox = context.findRenderObject() as RenderBox?;
                if (renderBox != null && renderBox.hasSize) {
                  final topLeft = renderBox.localToGlobal(Offset.zero);
                  onTap(topLeft & renderBox.size);
                }
              },
        child: AnimatedContainer(
          duration: AnimationConfig.hoverDuration,
          curve: AnimationConfig.curve,
          transformAlignment: Alignment.center,
          transform: Matrix4.identity()
            ..translateByDouble(0.0, lift, 0.0, 1.0)
            ..scaleByDouble(scale, scale, 1.0, 1.0)
            ..rotateZ(tiltRad),
          child: TarotCardView(
            isFaceUp: false,
            backImageProvider: backImageProvider,
            backCacheWidth: backCacheWidth,
            isHighlighted: isHovered,
            elevation: isHovered ? 0.6 : 0.0,
          ),
        ),
      ),
    );
  }
}

class _PickedSilhouette extends StatelessWidget {
  const _PickedSilhouette();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppTheme.silhouetteFill,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: AppTheme.silhouetteBorder, width: 1.0),
      ),
    );
  }
}
