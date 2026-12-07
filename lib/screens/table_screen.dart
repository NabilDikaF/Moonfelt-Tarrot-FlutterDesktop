import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../config/animation_config.dart';
import '../config/app_constants.dart';
import '../config/app_theme.dart';
import '../config/debug_flags.dart';
import '../logic/reading_controller.dart';
import '../models/app_settings.dart';
import '../providers/app_providers.dart';
import '../services/audio_service.dart';
import '../widgets/app_back_button.dart';
import '../widgets/app_button.dart';
import '../widgets/card_grid.dart';
import '../widgets/circular_reshuffle_button.dart';
import '../widgets/deal_animation_overlay.dart';
import '../widgets/focused_cards_view.dart';
import '../widgets/glass_panel.dart';
import '../widgets/meaning_toggle_button.dart';
import '../widgets/shuffle_animation.dart';
import '../widgets/slot_bar.dart';
import '../widgets/table_backdrop.dart';
import '../widgets/tarot_card_view.dart';

/// Menghasilkan teks petunjuk jumlah pilihan di atas grid meja.
/// Mengembalikan null saat slot sudah penuh.
String? buildPickingHintText({
  required int targetCount,
  required int pickedCount,
}) {
  if (pickedCount >= targetCount) {
    return null;
  }
  if (pickedCount == 0) {
    return 'PILIH $targetCount KARTU';
  }
  final remaining = targetCount - pickedCount;
  return 'PILIH $remaining KARTU LAGI';
}

/// Layar meja tarot: kocok, sebar grid 78 kartu, pilih ke slot bar, fokus, dan buka.
class TableScreen extends ConsumerStatefulWidget {
  const TableScreen({super.key});

  @override
  ConsumerState<TableScreen> createState() => _TableScreenState();
}

class _TableScreenState extends ConsumerState<TableScreen>
    with TickerProviderStateMixin {
  final FocusNode _focusNode = FocusNode();
  final ScrollController _gridScrollController = ScrollController();
  final GlobalKey _stackKey = GlobalKey();
  final List<GlobalKey> _slotKeys = List<GlobalKey>.generate(
    AppConstants.maxCardCount,
    (_) => GlobalKey(),
  );
  final ImageProvider _sharedBackProvider = const AssetImage(
    AppConstants.cardBackAsset,
  );

  final List<_FlyingCardEntry> _flights = [];
  final Set<int> _flipCompletedSlots = {};
  final Set<int> _hiddenDuringDeal = {};
  final Set<String> _warnedReversedFallbackIds = {};
  bool _startedInitialReading = false;
  int _lastGeneration = -1;
  int _dealSetupGeneration = -1;
  int _lastShuffleAudioGeneration = -1;
  int _lastDealAudioGeneration = -1;
  AudioService? _audioService;
  Timer? _cleanModeTimer;
  bool _isCleanHidden = false;
  bool _showExitConfirmation = false;
  bool _cleanModeConfigured = false;
  int _lastCleanDelaySec = -1;

  @override
  void dispose() {
    _audioService?.stop();
    _cleanModeTimer?.cancel();
    _cancelAllFlights();
    _gridScrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _resetCleanModeTimer(AppSettings settings) {
    _cleanModeTimer?.cancel();
    _cleanModeTimer = null;
    if (!settings.cleanMode) {
      return;
    }
    _cleanModeTimer = Timer(
      Duration(seconds: settings.cleanModeDelaySec),
      () {
        if (mounted && ref.read(settingsProvider).cleanMode) {
          setState(() {
            _isCleanHidden = true;
          });
        }
      },
    );
  }

  void _onUserActivity(AppSettings settings) {
    if (!settings.cleanMode) {
      return;
    }
    if (_isCleanHidden && mounted) {
      setState(() {
        _isCleanHidden = false;
      });
    }
    _resetCleanModeTimer(settings);
  }

  void _cancelAllFlights() {
    for (final flight in _flights) {
      flight.staggerTimer?.cancel();
      flight.controller.dispose();
    }
    _flights.clear();
  }

  Rect? _rectInStack(GlobalKey key) {
    final stackBox = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    final targetBox = key.currentContext?.findRenderObject() as RenderBox?;
    if (stackBox == null ||
        targetBox == null ||
        !stackBox.hasSize ||
        !targetBox.hasSize) {
      return null;
    }
    final topLeft = stackBox.globalToLocal(
      targetBox.localToGlobal(Offset.zero),
    );
    return topLeft & targetBox.size;
  }

  Rect _globalRectToStack(Rect globalRect) {
    final stackBox = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    if (stackBox == null || !stackBox.hasSize) {
      return globalRect;
    }
    final topLeft = stackBox.globalToLocal(globalRect.topLeft);
    return topLeft & globalRect.size;
  }

  void _launchFlight({
    required int slotIndex,
    required Rect startRectInStack,
    required int generation,
    Duration delay = Duration.zero,
  }) {
    final targetRect = _rectInStack(_slotKeys[slotIndex]);
    if (targetRect == null) {
      _maybeEnterFocusing();
      return;
    }

    final controller = AnimationController(
      vsync: this,
      duration: AnimationConfig.flightDuration,
    );
    final entry = _FlyingCardEntry(
      slotIndex: slotIndex,
      startRect: startRectInStack,
      endRect: targetRect,
      controller: controller,
    );

    setState(() {
      _flights.add(entry);
    });

    void finishFlight() {
      if (!mounted) return;
      final current = ref.read(readingProvider);
      if (current.readingGeneration != generation) return;
      setState(() {
        _flights.remove(entry);
      });
      entry.controller.dispose();
      _maybeEnterFocusing();
    }

    controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        finishFlight();
      }
    });

    if (delay == Duration.zero) {
      controller.forward();
    } else {
      entry.staggerTimer = Timer(delay, () {
        if (!mounted) return;
        final current = ref.read(readingProvider);
        if (current.readingGeneration != generation) return;
        controller.forward();
      });
    }
  }

  void _maybeEnterFocusing() {
    final state = ref.read(readingProvider);
    if (state.phase == ReadingPhase.picking &&
        state.isSlotFull &&
        _flights.isEmpty) {
      ref.read(readingProvider.notifier).beginFocusing();
    }
  }

  void _playPick() {
    final currentSettings = ref.read(settingsProvider);
    _audioService?.playPick(
      enabled: currentSettings.sfxEnabled,
      volume: currentSettings.sfxVolume,
    );
  }

  void _handleCardTap(int tablePosition, Rect cardGlobalRect) {
    final before = ref.read(readingProvider);
    if (before.phase != ReadingPhase.picking ||
        before.isSlotFull ||
        before.pickedPositions.contains(tablePosition)) {
      return;
    }

    ref.read(readingProvider.notifier).pickCard(tablePosition);
    final after = ref.read(readingProvider);
    if (after.pickedCards.length <= before.pickedCards.length) return;
    _playPick();

    final slotIndex = after.pickedCards.length - 1;
    _launchFlight(
      slotIndex: slotIndex,
      startRectInStack: _globalRectToStack(cardGlobalRect),
      generation: after.readingGeneration,
    );
  }

  void _handlePickRandom() {
    final before = ref.read(readingProvider);
    if (before.phase != ReadingPhase.picking || before.isSlotFull) {
      return;
    }

    ref.read(readingProvider.notifier).pickRandomRemaining();
    final after = ref.read(readingProvider);
    final addedCount = after.pickedCards.length - before.pickedCards.length;
    if (addedCount <= 0) return;
    _playPick();

    final stackBox = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    final stackSize = stackBox?.size ?? const Size(1280, 720);
    final fallbackOrigin = Rect.fromCenter(
      center: Offset(stackSize.width / 2, stackSize.height * 0.35),
      width: 96,
      height: 96 / AppConstants.cardAspectRatio,
    );

    for (var i = 0; i < addedCount; i++) {
      final slotIndex = before.pickedCards.length + i;
      _launchFlight(
        slotIndex: slotIndex,
        startRectInStack: fallbackOrigin,
        generation: after.readingGeneration,
        delay: Duration(milliseconds: i * AnimationConfig.flightStaggerMs),
      );
    }
  }

  void _handleToggleMeaning() {
    playUiClick(ref);
    final settings = ref.read(settingsProvider);
    _onUserActivity(settings);
    final next = !settings.showMeaning;
    if (next && ref.read(readingProvider).revealedSlotIndices.isNotEmpty) {
      ref.read(readingProvider.notifier).syncActiveToLastRevealed();
    }
    ref.read(settingsProvider.notifier).setShowMeaning(next);
  }

  void _handleReshuffle() {
    final state = ref.read(readingProvider);
    final deckLoad = ref.read(deckLoadProvider).asData?.value;
    if (!state.canReshuffle || deckLoad == null) {
      return;
    }
    _audioService?.stop();
    _cancelAllFlights();
    _flipCompletedSlots.clear();
    _hiddenDuringDeal.clear();
    _warnedReversedFallbackIds.clear();
    _dealSetupGeneration = -1;
    ref.read(readingProvider.notifier).reshuffle(deckLoad.cards);
    if (!_focusNode.hasFocus) {
      _focusNode.requestFocus();
    }
  }

  void _exitToMenuNow() {
    _audioService?.stop();
    _cleanModeTimer?.cancel();
    _cleanModeTimer = null;
    _cancelAllFlights();
    _warnedReversedFallbackIds.clear();
    ref.read(readingProvider.notifier).reset();
    ref.read(activeScreenProvider.notifier).goTo(AppScreen.menu);
  }

  void _handleBackRequest() {
    final settings = ref.read(settingsProvider);
    _onUserActivity(settings);
    if (_showExitConfirmation) {
      _dismissExitConfirmation();
      return;
    }
    if (ref.read(readingProvider).pickedCards.isEmpty) {
      _exitToMenuNow();
      return;
    }
    playUiClick(ref);
    _cleanModeTimer?.cancel();
    _cleanModeTimer = null;
    setState(() {
      _isCleanHidden = false;
      _showExitConfirmation = true;
    });
  }

  void _dismissExitConfirmation() {
    if (!_showExitConfirmation) return;
    playUiClick(ref);
    setState(() {
      _showExitConfirmation = false;
    });
    _resetCleanModeTimer(ref.read(settingsProvider));
    if (mounted && !_focusNode.hasFocus) {
      _focusNode.requestFocus();
    }
  }

  void _completeDealingNow() {
    if (!mounted || ref.read(readingProvider).phase != ReadingPhase.dealing) {
      return;
    }
    _audioService?.stop();
    setState(() {
      _hiddenDuringDeal.clear();
    });
    ref.read(readingProvider.notifier).onDealComplete();
    if (mounted && !_focusNode.hasFocus) {
      _focusNode.requestFocus();
    }
  }

  void _playFlipIfRevealed(int beforeCount) {
    final after = ref.read(readingProvider);
    if (after.revealedSlotIndices.length <= beforeCount) return;
    final currentSettings = ref.read(settingsProvider);
    _audioService?.playFlip(
      enabled: currentSettings.sfxEnabled,
      volume: currentSettings.sfxVolume,
    );
  }

  void _handleRevealNext() {
    final beforeCount = ref.read(readingProvider).revealedSlotIndices.length;
    ref.read(readingProvider.notifier).revealNext();
    _playFlipIfRevealed(beforeCount);
  }

  void _handleRevealAt(int slotIndex) {
    final beforeCount = ref.read(readingProvider).revealedSlotIndices.length;
    ref.read(readingProvider.notifier).revealAt(slotIndex);
    _playFlipIfRevealed(beforeCount);
  }

  void _scrollGridBy(double delta) {
    if (!_gridScrollController.hasClients) return;
    final position = _gridScrollController.position;
    final next = (position.pixels + delta).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    _gridScrollController.animateTo(
      next,
      duration: AnimationConfig.scrollSmoothDuration,
      curve: AnimationConfig.curve,
    );
  }

  KeyEventResult _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    _onUserActivity(ref.read(settingsProvider));
    final key = event.logicalKey;
    final readingState = ref.read(readingProvider);

    if (key == LogicalKeyboardKey.escape) {
      _handleBackRequest();
      return KeyEventResult.handled;
    }
    if (_showExitConfirmation) {
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyR) {
      _handleReshuffle();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.space &&
        readingState.phase == ReadingPhase.dealing) {
      _completeDealingNow();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.space &&
        readingState.phase == ReadingPhase.revealing) {
      _handleRevealNext();
      return KeyEventResult.handled;
    }
    if (readingState.phase == ReadingPhase.picking) {
      if (key == LogicalKeyboardKey.arrowDown) {
        _scrollGridBy(AnimationConfig.scrollKeyStepPx);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowUp) {
        _scrollGridBy(-AnimationConfig.scrollKeyStepPx);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.pageDown) {
        final pageStep = _gridScrollController.hasClients
            ? _gridScrollController.position.viewportDimension * 0.85
            : AnimationConfig.scrollKeyStepPx * 3;
        _scrollGridBy(pageStep);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.pageUp) {
        final pageStep = _gridScrollController.hasClients
            ? _gridScrollController.position.viewportDimension * 0.85
            : AnimationConfig.scrollKeyStepPx * 3;
        _scrollGridBy(-pageStep);
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final deckLoad = ref.watch(deckLoadProvider);
    final meaningsLoad = ref.watch(meaningsLoadProvider);
    final meaningsResult = meaningsLoad.asData?.value;
    final readingState = ref.watch(readingProvider);
    final settings = ref.watch(settingsProvider);
    _audioService = ref.read(audioServiceProvider);

    if (readingState.deck.isNotEmpty &&
        readingState.phase == ReadingPhase.shuffling &&
        _lastShuffleAudioGeneration != readingState.readingGeneration) {
      _lastShuffleAudioGeneration = readingState.readingGeneration;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final current = ref.read(readingProvider);
        if (current.deck.isEmpty || current.phase != ReadingPhase.shuffling) {
          return;
        }
        final currentSettings = ref.read(settingsProvider);
        _audioService?.playShuffle(
          enabled: currentSettings.sfxEnabled,
          volume: currentSettings.sfxVolume,
        );
      });
    }

    if (readingState.deck.isNotEmpty &&
        readingState.phase == ReadingPhase.dealing &&
        _lastDealAudioGeneration != readingState.readingGeneration) {
      _lastDealAudioGeneration = readingState.readingGeneration;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final current = ref.read(readingProvider);
        if (current.deck.isEmpty || current.phase != ReadingPhase.dealing) {
          return;
        }
        final currentSettings = ref.read(settingsProvider);
        _audioService?.playDeal(
          enabled: currentSettings.sfxEnabled,
          volume: currentSettings.sfxVolume,
        );
      });
    }

    if (settings.cleanMode != _cleanModeConfigured ||
        settings.cleanModeDelaySec != _lastCleanDelaySec) {
      _cleanModeConfigured = settings.cleanMode;
      _lastCleanDelaySec = settings.cleanModeDelaySec;
      if (!settings.cleanMode) {
        _cleanModeTimer?.cancel();
        _cleanModeTimer = null;
        _isCleanHidden = false;
      } else {
        _resetCleanModeTimer(settings);
      }
    }

    final effectiveCleanHidden =
        settings.cleanMode && _isCleanHidden && !_showExitConfirmation;

    if (readingState.readingGeneration != _lastGeneration) {
      _lastGeneration = readingState.readingGeneration;
      _cancelAllFlights();
      _flipCompletedSlots.clear();
      _hiddenDuringDeal.clear();
      _warnedReversedFallbackIds.clear();
      _dealSetupGeneration = -1;
    }

    if (readingState.phase == ReadingPhase.dealing &&
        _dealSetupGeneration != readingState.readingGeneration) {
      _dealSetupGeneration = readingState.readingGeneration;
      _hiddenDuringDeal
        ..clear()
        ..addAll(readingState.deck.map((d) => d.tablePosition));
      if (_gridScrollController.hasClients &&
          _gridScrollController.offset != 0.0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _gridScrollController.hasClients) {
            _gridScrollController.jumpTo(0.0);
          }
        });
      }
    }

    deckLoad.whenData((result) {
      if (!_startedInitialReading) {
        _startedInitialReading = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            ref.read(readingProvider.notifier).startNewReading(result.cards);
          }
        });
      }
    });

    final incomingSlots = {for (final f in _flights) f.slotIndex};

    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: (_, event) => _handleKeyEvent(event),
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerHover: (_) => _onUserActivity(settings),
        onPointerMove: (_) => _onUserActivity(settings),
        onPointerDown: (_) => _onUserActivity(settings),
        onPointerSignal: (_) => _onUserActivity(settings),
        child: MouseRegion(
          key: const Key('table_clean_cursor_region'),
          cursor: effectiveCleanHidden
              ? SystemMouseCursors.none
              : MouseCursor.defer,
          child: Scaffold(
            body: TableBackdrop(
              showCornerOrnaments: true,
              child: SafeArea(
                child: LayoutBuilder(
                  builder: (context, viewportConstraints) {
                    final headerHeight = AppTheme.responsiveHeaderHeight(
                      viewportConstraints.maxHeight,
                    );
                    return deckLoad.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(color: AppTheme.accent),
                  ),
                  error: (error, _) => Center(
                    child: Text(
                      'Gagal memuat meja: $error',
                      style: AppTheme.bodyStyle.copyWith(color: AppTheme.error),
                    ),
                  ),
                  data: (_) {
                    if (readingState.deck.isEmpty) {
                      return const Center(
                        child: CircularProgressIndicator(color: AppTheme.accent),
                      );
                    }

                    final isFocusOrReveal =
                        readingState.phase == ReadingPhase.focusing ||
                        readingState.phase == ReadingPhase.revealing;
                    final pickingHint =
                        readingState.phase == ReadingPhase.picking
                        ? buildPickingHintText(
                            targetCount: readingState.targetCount,
                            pickedCount: readingState.pickedCards.length,
                          )
                        : null;

                    final Widget tableGridColumn = Column(
                      children: [
                        // Ruang header responsif agar tombol kocok ulang & teks petunjuk tidak menutupi grid.
                        SizedBox(height: headerHeight),
                        Expanded(
                          child: ShaderMask(
                            blendMode: BlendMode.dstIn,
                            shaderCallback: (bounds) {
                              const fadeHeight = AppTheme.gridBottomFadeHeight;
                              final stopStart = bounds.height > fadeHeight
                                  ? (bounds.height - fadeHeight) / bounds.height
                                  : 0.85;
                              return LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: const [
                                  AppTheme.maskOpaque,
                                  AppTheme.maskOpaque,
                                  AppTheme.transparent,
                                ],
                                stops: [0.0, stopStart, 1.0],
                              ).createShader(bounds);
                            },
                            child: CardGrid(
                              key: ValueKey(
                                'grid_${readingState.readingGeneration}',
                              ),
                              deck: readingState.deck,
                              tableTilts: readingState.tableTilts,
                              pickedPositions: readingState.pickedPositions,
                              scrollController: _gridScrollController,
                              backImageProvider: _sharedBackProvider,
                              isInputLocked: readingState.isInputLocked,
                              isDealing:
                                  readingState.phase == ReadingPhase.dealing,
                              hiddenPositionsDuringDeal:
                                  readingState.phase == ReadingPhase.dealing
                                  ? _hiddenDuringDeal
                                  : const {},
                              onCardTap: _handleCardTap,
                            ),
                          ),
                        ),
                        SlotBar(
                          targetCount: readingState.targetCount,
                          pickedCount: readingState.pickedCards.length,
                          slotKeys: _slotKeys,
                          incomingSlotIndices: incomingSlots,
                          isInputLocked: readingState.isInputLocked,
                          backImageProvider: _sharedBackProvider,
                          hideChrome: effectiveCleanHidden,
                          onPickRandom: _handlePickRandom,
                        ),
                      ],
                    );

                    return Stack(
                      key: _stackKey,
                      children: [
                        if (readingState.phase == ReadingPhase.shuffling)
                          ShuffleAnimation(
                            key: ValueKey('shuffle_${readingState.readingGeneration}'),
                            cardWidth: AnimationConfig.shuffleDeckCardWidth,
                            backImageProvider: _sharedBackProvider,
                            onComplete: () {
                              if (!mounted) return;
                              ref.read(readingProvider.notifier).onShuffleComplete();
                            },
                          )
                        else if (DebugFlags.noFadeSplit)
                          // TODO(remove): Hilangkan AnimatedOpacity pembungkus grid + SlotBar saat NO_FADE_SPLIT=true.
                          (isFocusOrReveal
                              ? const SizedBox.shrink()
                              : tableGridColumn)
                        else
                          IgnorePointer(
                            ignoring: isFocusOrReveal,
                            child: AnimatedOpacity(
                              opacity: isFocusOrReveal ? 0.0 : 1.0,
                              duration: AnimationConfig.focusDuration,
                              curve: AnimationConfig.curve,
                              child: tableGridColumn,
                            ),
                          ),
                        if (readingState.phase == ReadingPhase.dealing)
                          DealAnimationOverlay(
                            key: ValueKey('deal_${readingState.readingGeneration}'),
                            deck: readingState.deck,
                            tableTilts: readingState.tableTilts,
                            backImageProvider: _sharedBackProvider,
                            onCardsLanded: (positions) {
                              if (mounted) {
                                setState(() {
                                  _hiddenDuringDeal.removeAll(positions);
                                });
                              }
                            },
                            onComplete: _completeDealingNow,
                            onSkip: _completeDealingNow,
                          ),
                        if (isFocusOrReveal)
                          FocusedCardsView(
                            key: ValueKey(
                              'focus_${readingState.readingGeneration}',
                            ),
                            pickedCards: readingState.pickedCards,
                            revealedSlotIndices: readingState.revealedSlotIndices,
                            flipCompletedSlots: _flipCompletedSlots,
                            showCardName: settings.showCardName,
                            showMeaning: settings.showMeaning,
                            language: settings.language,
                            activeSlotIndex: readingState.activeSlotIndex,
                            lastRevealedSlotIndex: readingState.lastRevealedSlotIndex,
                            isFocusing:
                                readingState.phase == ReadingPhase.focusing,
                            topInset: headerHeight,
                            backImageProvider: _sharedBackProvider,
                            cardNameResolver: (card) =>
                                meaningsResult?.displayNameFor(card) ?? card.nameEn,
                            meaningResolver: (card) {
                              final meaning = meaningsResult?.meaningFor(card.id);
                              if (settings.showMeaning &&
                                  meaning != null &&
                                  !meaning.hasReversedText) {
                                final isCardReversed = readingState.pickedCards.any(
                                  (d) =>
                                      d.card.id == card.id &&
                                      d.reversed,
                                );
                                if (isCardReversed &&
                                    _warnedReversedFallbackIds.add(
                                      '${settings.language}:${card.id}',
                                    )) {
                                  debugPrint(
                                    'Reversed meaning fallback to upright for ${card.id} (${settings.language}).',
                                  );
                                }
                              }
                              return meaning;
                            },
                            onFocusComplete: () {
                              if (!mounted) return;
                              ref.read(readingProvider.notifier).onFocusComplete();
                              if (mounted && !_focusNode.hasFocus) {
                                _focusNode.requestFocus();
                              }
                            },
                            onCardTap: _handleRevealAt,
                            onSelectActiveCard: (slotIndex) {
                              if (slotIndex != readingState.activeSlotIndex) {
                                playUiClick(ref);
                              }
                              ref.read(readingProvider.notifier).selectActiveSlot(slotIndex);
                            },
                            onCardFlipComplete: (slotIndex) {
                              if (mounted) {
                                setState(() {
                                  _flipCompletedSlots.add(slotIndex);
                                });
                              }
                            },
                          ),
                        for (final flight in _flights)
                          _FlyingCardOverlay(
                            entry: flight,
                            backImageProvider: _sharedBackProvider,
                          ),
                        // Header atas berada di dalam batas tableCornerClearance agar ornamen sudut emas utuh.
                        Positioned(
                          top: AppTheme.backButtonTop,
                          left: AppTheme.backButtonLeft,
                          right: AppTheme.backButtonLeft,
                          height: AppTheme.buttonHeightSmall,
                          child: Row(
                            children: [
                              SizedBox(
                                width: 176,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: DebugFlags.noFadeAll
                                      // TODO(remove): Bypass AnimatedOpacity header saat NO_FADE_ALL=true.
                                      ? (effectiveCleanHidden
                                            ? const SizedBox.shrink()
                                            : AppBackButton(
                                                key: const Key('table_back_button'),
                                                onPressed: _handleBackRequest,
                                              ))
                                      : IgnorePointer(
                                          ignoring: effectiveCleanHidden,
                                          child: AnimatedOpacity(
                                            key: const Key('table_back_opacity'),
                                            opacity:
                                                effectiveCleanHidden ? 0.0 : 1.0,
                                            duration:
                                                AnimationConfig.captionFadeDuration,
                                            curve: AnimationConfig.curve,
                                            child: AppBackButton(
                                              key: const Key('table_back_button'),
                                              onPressed: _handleBackRequest,
                                            ),
                                          ),
                                        ),
                                ),
                              ),
                              Expanded(
                                child: Center(
                                  child: isFocusOrReveal &&
                                          readingState.question.isNotEmpty
                                      ? Text(
                                          '"${readingState.question}"',
                                          key: const Key('reading_question_banner'),
                                          style: AppTheme.questionBannerStyle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        )
                                      : (DebugFlags.noFadeSplit
                                            // TODO(remove): Bypass AnimatedOpacity petunjuk pilih saat NO_FADE_SPLIT=true.
                                            ? ((!effectiveCleanHidden &&
                                                      pickingHint != null)
                                                  ? Text(
                                                      pickingHint,
                                                      style: AppTheme
                                                          .pickingHintStyle,
                                                    )
                                                  : const SizedBox.shrink())
                                            : AnimatedOpacity(
                                                key: const Key(
                                                  'picking_hint_opacity',
                                                ),
                                                opacity: (!effectiveCleanHidden &&
                                                        pickingHint != null)
                                                    ? 1.0
                                                    : 0.0,
                                                duration: AnimationConfig
                                                    .captionFadeDuration,
                                                curve: AnimationConfig.curve,
                                                child: Text(
                                                  pickingHint ?? '',
                                                  style: AppTheme.pickingHintStyle,
                                                ),
                                              )),
                                ),
                              ),
                              SizedBox(
                                width: 176,
                                child: Align(
                                  alignment: Alignment.centerRight,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      DebugFlags.noFadeAll
                                          // TODO(remove): Bypass AnimatedOpacity header saat NO_FADE_ALL=true.
                                          ? (effectiveCleanHidden
                                                ? const SizedBox.shrink()
                                                : MeaningToggleButton(
                                                    key: const Key(
                                                      'meaning_toggle_button',
                                                    ),
                                                    isMeaningVisible:
                                                        settings.showMeaning,
                                                    onPressed:
                                                        _handleToggleMeaning,
                                                  ))
                                          : IgnorePointer(
                                              ignoring: effectiveCleanHidden,
                                              child: AnimatedOpacity(
                                                key: const Key(
                                                  'meaning_toggle_opacity',
                                                ),
                                                opacity: effectiveCleanHidden
                                                    ? 0.0
                                                    : 1.0,
                                                duration: AnimationConfig
                                                    .captionFadeDuration,
                                                curve: AnimationConfig.curve,
                                                child: MeaningToggleButton(
                                                  key: const Key(
                                                    'meaning_toggle_button',
                                                  ),
                                                  isMeaningVisible:
                                                      settings.showMeaning,
                                                  onPressed: _handleToggleMeaning,
                                                ),
                                              ),
                                            ),
                                      const SizedBox(width: 10),
                                      DebugFlags.noFadeAll
                                          // TODO(remove): Bypass AnimatedOpacity header saat NO_FADE_ALL=true.
                                          ? (effectiveCleanHidden
                                                ? const SizedBox.shrink()
                                                : CircularReshuffleButton(
                                                    key: const Key(
                                                      'reshuffle_button',
                                                    ),
                                                    enabled: readingState
                                                        .canReshuffle,
                                                    onPressed: _handleReshuffle,
                                                  ))
                                          : IgnorePointer(
                                              ignoring: effectiveCleanHidden,
                                              child: AnimatedOpacity(
                                                key: const Key(
                                                  'reshuffle_opacity',
                                                ),
                                                opacity: effectiveCleanHidden
                                                    ? 0.0
                                                    : 1.0,
                                                duration: AnimationConfig
                                                    .captionFadeDuration,
                                                curve: AnimationConfig.curve,
                                                child: CircularReshuffleButton(
                                                  key: const Key(
                                                    'reshuffle_button',
                                                  ),
                                                  enabled:
                                                      readingState.canReshuffle,
                                                  onPressed: _handleReshuffle,
                                                ),
                                              ),
                                            ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_showExitConfirmation)
                          Positioned.fill(
                            key: const Key('exit_confirmation_overlay'),
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: _dismissExitConfirmation,
                              child: ColoredBox(
                                color: AppTheme.dialogScrim,
                                child: Center(
                                  child: GestureDetector(
                                    onTap: () {},
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxWidth:
                                            AppTheme.exitConfirmDialogMaxWidth,
                                      ),
                                      child: GlassPanel(
                                        padding: const EdgeInsets.all(
                                          AppTheme.spaceLg,
                                        ),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Kembali ke menu? Pembacaan saat ini akan hilang.',
                                              style: AppTheme.bodyStyle,
                                            ),
                                            const SizedBox(
                                              height: AppTheme.spaceLg,
                                            ),
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.end,
                                              children: [
                                                AppButton(
                                                  key: const Key(
                                                    'exit_cancel_button',
                                                  ),
                                                  label: 'Batal',
                                                  variant:
                                                      AppButtonVariant.subtle,
                                                  size: AppButtonSize.medium,
                                                  onPressed:
                                                      _dismissExitConfirmation,
                                                ),
                                                const SizedBox(
                                                  width: AppTheme.spaceSm + 4,
                                                ),
                                                AppButton(
                                                  key: const Key(
                                                    'exit_confirm_button',
                                                  ),
                                                  label: 'Ya, kembali',
                                                  variant:
                                                      AppButtonVariant.primary,
                                                  size: AppButtonSize.medium,
                                                  onPressed: _exitToMenuNow,
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FlyingCardEntry {
  _FlyingCardEntry({
    required this.slotIndex,
    required this.startRect,
    required this.endRect,
    required this.controller,
  });

  final int slotIndex;
  final Rect startRect;
  final Rect endRect;
  final AnimationController controller;
  Timer? staggerTimer;
}

class _FlyingCardOverlay extends StatelessWidget {
  const _FlyingCardOverlay({
    required this.entry,
    required this.backImageProvider,
  });

  final _FlyingCardEntry entry;
  final ImageProvider backImageProvider;

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: entry.controller,
      curve: AnimationConfig.landingSpringCurve,
    );

    return AnimatedBuilder(
      animation: entry.controller,
      builder: (context, _) {
        final t = curved.value;
        final rect = Rect.lerp(entry.startRect, entry.endRect, t)!;
        final clamped = entry.controller.value.clamp(0.0, 1.0);
        final arc = math.sin(clamped * math.pi);
        final arcY = -arc * AnimationConfig.flightArcHeightPx;

        return Positioned(
          left: rect.left,
          top: rect.top + arcY,
          width: rect.width,
          height: rect.height,
          child: IgnorePointer(
            child: TarotCardView(
              isFaceUp: false,
              backImageProvider: backImageProvider,
              backCacheWidth: 160,
              elevation: arc,
            ),
          ),
        );
      },
    );
  }
}
