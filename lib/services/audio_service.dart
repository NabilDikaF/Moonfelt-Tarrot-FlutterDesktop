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

  Future<AudioPlayer> _ensurePlayer() async {
    final existing = _player;
    if (existing != null) return existing;
    final created = AudioPlayer();
    await created.setReleaseMode(AudioService.playerReleaseMode);
    _player = created;
    return created;
  }

  @override
  Future<void> playAsset(String assetPath, double volume) async {
    final player = await _ensurePlayer();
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

/// Layanan efek suara (SFX) dengan pemutar terpisah untuk suara panjang dan pendek.
/// Kedua pemutar dibuat secara malas saat suara diputar oleh aksi pengguna
/// (`ReleaseMode.stop`, tidak pernah loop, tanpa putar otomatis saat aplikasi dibuka).
class AudioService {
  static const ReleaseMode playerReleaseMode = ReleaseMode.stop;

  AudioService({
    SfxPlayerBackend? longBackend,
    SfxPlayerBackend? shortBackend,
  }) : _longBackend = longBackend ?? _AudioPlayersBackend(),
       _shortBackend = shortBackend ?? _AudioPlayersBackend();

  final SfxPlayerBackend _longBackend;
  final SfxPlayerBackend _shortBackend;

  Future<void> _play(
    SfxPlayerBackend target,
    String assetPath,
    String action, {
    required bool enabled,
    required double volume,
  }) async {
    if (!enabled) return;
    final clamped = AppSettings.clampSfxVolume(volume);
    if (clamped <= 0.0) return;
    try {
      await target.playAsset(assetPath, clamped);
    } catch (error) {
      debugPrint('AudioService $action fallback: $error');
    }
  }

  Future<void> _stopBackend(SfxPlayerBackend target) async {
    try {
      await target.stop();
    } catch (error) {
      debugPrint('AudioService stop fallback: $error');
    }
  }

  Future<void> _disposeBackend(SfxPlayerBackend target) async {
    try {
      await target.dispose();
    } catch (error) {
      debugPrint('AudioService dispose fallback: $error');
    }
  }

  Future<void> playShuffle({
    required bool enabled,
    required double volume,
  }) => _play(
    _longBackend,
    AppConstants.shuffleSfxAsset,
    'playShuffle',
    enabled: enabled,
    volume: volume,
  );

  Future<void> playDeal({
    required bool enabled,
    required double volume,
  }) => _play(
    _longBackend,
    AppConstants.dealSfxAsset,
    'playDeal',
    enabled: enabled,
    volume: volume,
  );

  Future<void> playFlip({
    required bool enabled,
    required double volume,
  }) => _play(
    _shortBackend,
    AppConstants.flipSfxAsset,
    'playFlip',
    enabled: enabled,
    volume: volume,
  );

  Future<void> playPick({
    required bool enabled,
    required double volume,
  }) => _play(
    _shortBackend,
    AppConstants.pickSfxAsset,
    'playPick',
    enabled: enabled,
    volume: volume,
  );

  Future<void> playClick({
    required bool enabled,
    required double volume,
  }) => _play(
    _shortBackend,
    AppConstants.clickSfxAsset,
    'playClick',
    enabled: enabled,
    volume: volume,
  );

  Future<void> stop() async {
    await _stopBackend(_longBackend);
    await _stopBackend(_shortBackend);
  }

  Future<void> dispose() async {
    await _disposeBackend(_longBackend);
    await _disposeBackend(_shortBackend);
  }
}
