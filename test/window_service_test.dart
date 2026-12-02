import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'package:arcana_table/services/window_service.dart';

void main() {
  const minRatio = 16.0 / 10.0;
  const maxRatio = 16.0 / 9.0;

  void expectValid(Size size) {
    expect(size.width, greaterThanOrEqualTo(1280));
    expect(size.height, greaterThanOrEqualTo(720));
    final ratio = size.width / size.height;
    expect(ratio, greaterThanOrEqualTo(minRatio - 0.002));
    expect(ratio, lessThanOrEqualTo(maxRatio + 0.002));
  }

  group('clampWindowSize', () {
    test('keeps valid 16:9 and 16:10 sizes unchanged', () {
      expect(
        clampWindowSize(const Size(1280, 720)),
        const Size(1280, 720),
      );
      expect(
        clampWindowSize(const Size(1920, 1080)),
        const Size(1920, 1080),
      );
      expect(
        clampWindowSize(const Size(1600, 1000)),
        const Size(1600, 1000),
      );
    });

    test('enforces minimum 1280x720', () {
      final result = clampWindowSize(const Size(800, 500));
      expectValid(result);
      expect(result, const Size(1280, 720));
    });

    test('clamps ultra-wide ratio back inside 16:9', () {
      final wideHorizontal = clampWindowSize(
        const Size(2000, 800),
        previousSize: const Size(1422, 800),
      );
      expectValid(wideHorizontal);

      final wideVertical = clampWindowSize(
        const Size(1920, 720),
        previousSize: const Size(1920, 1080),
      );
      expectValid(wideVertical);
    });

    test('clamps tall ratio back inside 16:10', () {
      final tallVertical = clampWindowSize(
        const Size(1280, 1000),
        previousSize: const Size(1280, 800),
      );
      expectValid(tallVertical);

      final tallHorizontal = clampWindowSize(
        const Size(1280, 900),
        previousSize: const Size(1440, 900),
      );
      expectValid(tallHorizontal);
    });

    test('handles non-finite input safely', () {
      final result = clampWindowSize(const Size(double.nan, double.infinity));
      expectValid(result);
    });
  });
}
