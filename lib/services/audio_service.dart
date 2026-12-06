import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../config/app_constants.dart';
import '../models/app_settings.dart';

/// Abstraksi pemutar audio SFX agar `AudioService` mudah diuji tanpa kanal platform.
abstract class SfxPlayerBackend {
  Future<void> playAsset(String assetPath, double volume);
  Future<void> stop();
  Future<void> dispose();
}

class _AudioPlayersBackend implements SfxPlayerBackend {
  AudioPlayer? _player;

  AudioPlayer _ensurePlayer() {
    return _player ??= AudioPlayer()..setReleaseMode(ReleaseMode.stop);
  }

  @override
  Future<void> playAsset(String assetPath, double volume) async {
    final player = _ensurePlayer();
    await player.stop();
    await player.setVolume(volume);
    await player.play(AssetSource(assetPath));
  }

  @override
  Future<void> stop() async {
    final player = _player;
    if (player == null) return;
    await player.stop();
  }

  @override
  Future<void> dispose() async {
    final player = _player;
    _player = null;
    if (player == null) return;
    await player.dispose();
  }
}

/// Layanan efek suara (SFX) dengan fallback aman dan inisialisasi malas.
/// Jika `enabled == false` (default), tidak ada instance player yang dibuat.
class AudioService {
  AudioService({SfxPlayerBackend? backend})
    : _backend = backend ?? _AudioPlayersBackend();

  final SfxPlayerBackend _backend;

  Future<void> _play(
    String assetPath,
    String action, {
    required bool enabled,
    required double volume,
  }) async {
    if (!enabled) return;
    final clamped = AppSettings.clampSfxVolume(volume);
    if (clamped <= 0.0) return;
    try {
      await _backend.playAsset(assetPath, clamped);
    } catch (error) {
      debugPrint('AudioService $action fallback: $error');
    }
  }

  Future<void> playShuffle({
    required bool enabled,
    required double volume,
  }) => _play(
    AppConstants.shuffleSfxAsset,
    'playShuffle',
    enabled: enabled,
    volume: volume,
  );

  Future<void> playDeal({
    required bool enabled,
    required double volume,
  }) => _play(
    AppConstants.dealSfxAsset,
    'playDeal',
    enabled: enabled,
    volume: volume,
  );

  Future<void> playFlip({
    required bool enabled,
    required double volume,
  }) => _play(
    AppConstants.flipSfxAsset,
    'playFlip',
    enabled: enabled,
    volume: volume,
  );

  Future<void> playPick({
    required bool enabled,
    required double volume,
  }) => _play(
    AppConstants.pickSfxAsset,
    'playPick',
    enabled: enabled,
    volume: volume,
  );

  Future<void> playClick({
    required bool enabled,
    required double volume,
  }) => _play(
    AppConstants.clickSfxAsset,
    'playClick',
    enabled: enabled,
    volume: volume,
  );

  Future<void> stop() async {
    try {
      await _backend.stop();
    } catch (error) {
      debugPrint('AudioService stop fallback: $error');
    }
  }

  Future<void> dispose() async {
    try {
      await _backend.dispose();
    } catch (error) {
      debugPrint('AudioService dispose fallback: $error');
    }
  }
}
