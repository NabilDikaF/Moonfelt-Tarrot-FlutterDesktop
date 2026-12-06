import 'package:flutter_test/flutter_test.dart';

import 'package:arcana_table/config/app_constants.dart';
import 'package:arcana_table/services/audio_service.dart';

class _FakeSfxBackend implements SfxPlayerBackend {
  final List<({String assetPath, double volume})> played = [];
  int stopCalls = 0;
  int disposeCalls = 0;
  bool shouldThrow = false;

  @override
  Future<void> playAsset(String assetPath, double volume) async {
    if (shouldThrow) {
      throw StateError('Simulated audio error');
    }
    played.add((assetPath: assetPath, volume: volume));
  }

  @override
  Future<void> stop() async {
    if (shouldThrow) {
      throw StateError('Simulated stop error');
    }
    stopCalls++;
  }

  @override
  Future<void> dispose() async {
    if (shouldThrow) {
      throw StateError('Simulated dispose error');
    }
    disposeCalls++;
  }
}

void main() {
  group('AudioService', () {
    test('does nothing when disabled or volume is zero', () async {
      final backend = _FakeSfxBackend();
      final service = AudioService(backend: backend);

      await service.playShuffle(enabled: false, volume: 0.8);
      await service.playShuffle(enabled: true, volume: 0.0);
      await service.playShuffle(enabled: true, volume: -0.5);

      expect(backend.played, isEmpty);
    });

    test('plays shuffle asset with clamped volume when enabled', () async {
      final backend = _FakeSfxBackend();
      final service = AudioService(backend: backend);

      await service.playShuffle(enabled: true, volume: 0.75);
      await service.playShuffle(enabled: true, volume: 1.5);
      await service.playShuffle(enabled: true, volume: double.nan);

      expect(backend.played.length, 3);
      expect(backend.played[0].assetPath, AppConstants.shuffleSfxAsset);
      expect(backend.played[0].volume, 0.75);
      expect(backend.played[1].volume, 1.0);
      expect(backend.played[2].volume, AppConstants.defaultSfxVolume);
    });

    test('delegates stopShuffle and dispose safely', () async {
      final backend = _FakeSfxBackend();
      final service = AudioService(backend: backend);

      await service.stopShuffle();
      await service.dispose();

      expect(backend.stopCalls, 1);
      expect(backend.disposeCalls, 1);
    });

    test('swallows backend errors without throwing', () async {
      final backend = _FakeSfxBackend()..shouldThrow = true;
      final service = AudioService(backend: backend);

      await service.playShuffle(enabled: true, volume: 0.5);
      await service.stopShuffle();
      await service.dispose();
    });
  });
}
