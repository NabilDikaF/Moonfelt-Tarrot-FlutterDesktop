import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../config/animation_config.dart';
import '../config/app_constants.dart';
import '../config/app_theme.dart';
import '../models/tarot_card.dart';

/// Komponen kartu tarot dengan sisi belakang, sisi depan, dan animasi flip 3D sumbu Y.
class TarotCardView extends StatefulWidget {
  const TarotCardView({
    super.key,
    this.card,
    this.isFaceUp = false,
    this.isReversed = false,
    this.backImageProvider,
    this.frontCacheWidth,
    this.backCacheWidth,
    this.onTap,
    this.onFlipMidpoint,
    this.onFlipComplete,
    this.flipFromBackOnMount = false,
    this.isHighlighted = false,
    this.elevation = 0.0,
    this.showShadow = true,
  });

  final TarotCard? card;
  final bool isFaceUp;

  /// Hanya memutar gambar sisi depan 180 derajat saat terbuka agar punggung kartu identik.
  final bool isReversed;
  final ImageProvider? backImageProvider;
  final int? frontCacheWidth;
  final int? backCacheWidth;
  final VoidCallback? onTap;
  final VoidCallback? onFlipMidpoint;
  final VoidCallback? onFlipComplete;
  final bool flipFromBackOnMount;
  final bool isHighlighted;

  /// Ketinggian relatif kartu dari meja (`0.0` di meja hingga `1.0` melayang tinggi).
  final double elevation;

  /// Menonaktifkan bayangan bawaan kartu (mis. saat dirender di dalam `DeckStackView`).
  final bool showShadow;

  @override
  State<TarotCardView> createState() => _TarotCardViewState();
}

class _TarotCardViewState extends State<TarotCardView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flipController;
  late final Animation<double> _curvedFlip;
  bool _reportedFlipMidpoint = false;
  bool _reportedFlipComplete = false;

  @override
  void initState() {
    super.initState();
    final startsFaceUp = widget.isFaceUp && !widget.flipFromBackOnMount;
    _reportedFlipMidpoint = startsFaceUp;
    _flipController = AnimationController(
      vsync: this,
      duration: AnimationConfig.flipDuration,
      value: startsFaceUp ? 1.0 : 0.0,
    );
    _curvedFlip = CurvedAnimation(
      parent: _flipController,
      curve: AnimationConfig.curve,
    );
    _curvedFlip.addListener(_handleFlipProgress);
    _flipController.addStatusListener(_handleStatusChanged);
    if (widget.isFaceUp && widget.flipFromBackOnMount) {
      _flipController.forward();
    }
  }

  void _handleFlipProgress() {
    if (widget.isFaceUp &&
        !_reportedFlipMidpoint &&
        _curvedFlip.value >= 0.5) {
      _reportedFlipMidpoint = true;
      widget.onFlipMidpoint?.call();
    }
  }

  @override
  void didUpdateWidget(covariant TarotCardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isFaceUp != oldWidget.isFaceUp) {
      _reportedFlipMidpoint = false;
      _reportedFlipComplete = false;
      if (widget.isFaceUp) {
        _flipController.forward();
      } else {
        _flipController.reverse();
      }
    }
  }

  void _handleStatusChanged(AnimationStatus status) {
    if (status == AnimationStatus.completed &&
        widget.isFaceUp &&
        !_reportedFlipComplete) {
      _reportedFlipComplete = true;
      widget.onFlipComplete?.call();
    }
  }

  @override
  void dispose() {
    _curvedFlip.removeListener(_handleFlipProgress);
    _flipController.removeStatusListener(_handleStatusChanged);
    _flipController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _curvedFlip,
        builder: (context, _) {
          final t = _curvedFlip.value;
          final angle = t * math.pi;
          // Angkat kartu sedikit di pertengahan flip agar gerak terasa hidup dan fisik.
          final flipArc = math.sin(t * math.pi);
          final liftY = -flipArc * AnimationConfig.flipLiftPx;
          final effectiveElevation =
              (widget.elevation + flipArc * 0.6).clamp(0.0, 1.0);
          final showFront = t >= 0.5 && widget.card != null;

          final transform = Matrix4.identity()
            ..translateByDouble(0.0, liftY, 0.0, 1.0)
            ..setEntry(3, 2, 0.0012)
            ..rotateY(angle);

          return Transform(
            alignment: Alignment.center,
            transform: transform,
            child: showFront
                ? Transform(
                    alignment: Alignment.center,
                    // Balik kembali sumbu Y agar gambar depan tidak bercermin saat > 90 derajat.
                    transform: Matrix4.rotationY(math.pi),
                    child: _buildCardFrame(
                      elevation: effectiveElevation,
                      child: _FrontFace(
                        card: widget.card!,
                        isReversed: widget.isReversed,
                        cacheWidth: widget.frontCacheWidth,
                      ),
                    ),
                  )
                : _buildCardFrame(
                    elevation: effectiveElevation,
                    child: _BackFace(
                      imageProvider: widget.backImageProvider,
                      cacheWidth: widget.backCacheWidth,
                    ),
                  ),
          );
        },
      ),
    );
  }

  Widget _buildCardFrame({
    required Widget child,
    required double elevation,
  }) {
    final shadows = [
      if (widget.showShadow) ...AppTheme.cardShadowsForElevation(elevation),
      if (widget.isHighlighted) ...AppTheme.slotOccupiedShadows,
    ];

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        boxShadow: shadows,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        child: AspectRatio(
          aspectRatio: AppConstants.cardAspectRatio,
          child: child,
        ),
      ),
    );
  }
}

class _BackFace extends StatelessWidget {
  const _BackFace({this.imageProvider, this.cacheWidth});

  final ImageProvider? imageProvider;
  final int? cacheWidth;

  @override
  Widget build(BuildContext context) {
    final baseProvider =
        imageProvider ?? const AssetImage(AppConstants.cardBackAsset);
    final effectiveProvider = cacheWidth != null
        ? ResizeImage(baseProvider, width: cacheWidth)
        : baseProvider;

    return Image(
      image: effectiveProvider,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      errorBuilder: (context, error, stackTrace) {
        debugPrint('Card back image fallback: $error');
        return const _BackPlaceholder();
      },
    );
  }
}

class _BackPlaceholder extends StatelessWidget {
  const _BackPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardBackBase,
        border: Border.all(color: AppTheme.accent, width: 1.5),
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      ),
      child: Center(
        child: Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppTheme.accentMuted, width: 1.2),
          ),
        ),
      ),
    );
  }
}

class _FrontFace extends StatelessWidget {
  const _FrontFace({
    required this.card,
    this.isReversed = false,
    this.cacheWidth,
  });

  final TarotCard card;
  final bool isReversed;
  final int? cacheWidth;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      card.image,
      fit: BoxFit.cover,
      cacheWidth: cacheWidth,
      gaplessPlayback: true,
      errorBuilder: (context, error, stackTrace) {
        debugPrint('Missing front image for ${card.id} (${card.image}): $error');
        return _MissingFrontPlaceholder(card: card);
      },
    );

    if (!isReversed) {
      return image;
    }

    return Transform.rotate(
      key: ValueKey('reversed_front_${card.id}'),
      angle: math.pi,
      child: image,
    );
  }
}

class _MissingFrontPlaceholder extends StatelessWidget {
  const _MissingFrontPlaceholder({required this.card});

  final TarotCard card;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spaceMd),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        border: Border.all(color: AppTheme.accent, width: 1.2),
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      ),
      child: Center(
        child: Text(
          card.nameEn,
          style: AppTheme.cardCaptionStyle,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
