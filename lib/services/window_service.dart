import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:window_manager/window_manager.dart';

import '../config/app_constants.dart';

/// Menghitung ukuran window yang sudah di-clamp ke batas minimum dan rentang
/// rasio [minRatio]..[maxRatio] (default 16:10 hingga 16:9).
Size clampWindowSize(
  Size size, {
  Size? previousSize,
  double minWidth = AppConstants.minWindowWidth,
  double minHeight = AppConstants.minWindowHeight,
  double minRatio = AppConstants.minWindowAspectRatio,
  double maxRatio = AppConstants.maxWindowAspectRatio,
}) {
  var width = size.width.isFinite ? size.width : minWidth;
  var height = size.height.isFinite ? size.height : minHeight;

  if (width < minWidth) width = minWidth;
  if (height < minHeight) height = minHeight;

  final ratio = width / height;
  const epsilon = 1e-6;

  if (ratio > maxRatio + epsilon || ratio < minRatio - epsilon) {
    // Pertahankan sumbu yang paling banyak digeser pengguna agar resize terasa natural.
    final keepWidth = previousSize == null
        ? true
        : (width - previousSize.width).abs() >=
            (height - previousSize.height).abs();

    if (ratio > maxRatio + epsilon) {
      if (keepWidth) {
        height = (width / maxRatio).ceilToDouble();
      } else {
        width = (height * maxRatio).floorToDouble();
      }
    } else {
      if (keepWidth) {
        height = (width / minRatio).floorToDouble();
      } else {
        width = (height * minRatio).ceilToDouble();
      }
    }

    if (width < minWidth) {
      width = minWidth;
      height = (width / maxRatio).ceilToDouble().clamp(minHeight, width / minRatio);
    }
    if (height < minHeight) {
      height = minHeight;
    }

    // Jaga agar pembulatan piksel tidak mendorong rasio keluar dari batas.
    if (width / height > maxRatio + epsilon) {
      height = (width / maxRatio).ceilToDouble();
    } else if (width / height < minRatio - epsilon) {
      if (height > minHeight) {
        width = (height * minRatio).ceilToDouble();
      }
    }
  }

  return Size(width.roundToDouble(), height.roundToDouble());
}

/// Mengelola ukuran awal, batas minimum, dan penguncian rasio window desktop.
class WindowService {
  Window? _window;
  ListenerId? _listenerId;
  Timer? _resizeDebounce;
  Size? _lastAcceptedSize;
  bool _isApplyingClamp = false;

  Future<void> initialize({
    String title = AppConstants.appTitle,
    Size initialSize = const Size(
      AppConstants.initialWindowWidth,
      AppConstants.initialWindowHeight,
    ),
    Size minimumSize = const Size(
      AppConstants.minWindowWidth,
      AppConstants.minWindowHeight,
    ),
    double minAspectRatio = AppConstants.minWindowAspectRatio,
    double maxAspectRatio = AppConstants.maxWindowAspectRatio,
  }) async {
    try {
      final window = WindowManager.instance.getCurrent();
      if (window == null) {
        debugPrint('WindowService: current native window unavailable.');
        return;
      }
      _window = window;
      window.title = title;
      window.minimumSize = minimumSize.toNative();
      window.setSize(initialSize.toNative(), false);
      _lastAcceptedSize = initialSize;
      window.center();
      window.show();

      _listenerId = window.addListener((event) {
        if (event is! WindowResizedEvent || _isApplyingClamp) {
          return;
        }
        if (window.isFullScreen || window.isMaximized) {
          return;
        }
        final current = event.newSize.toSize();
        _resizeDebounce?.cancel();
        // Debounce singkat mencegah loop event OS saat setSize dipanggil.
        _resizeDebounce = Timer(const Duration(milliseconds: 60), () {
          _enforceClamp(
            window,
            current,
            minimumSize: minimumSize,
            minAspectRatio: minAspectRatio,
            maxAspectRatio: maxAspectRatio,
          );
        });
      });
    } catch (error) {
      debugPrint('WindowService initialize warning: $error');
    }
  }

  void _enforceClamp(
    Window window,
    Size current, {
    required Size minimumSize,
    required double minAspectRatio,
    required double maxAspectRatio,
  }) {
    final clamped = clampWindowSize(
      current,
      previousSize: _lastAcceptedSize,
      minWidth: minimumSize.width,
      minHeight: minimumSize.height,
      minRatio: minAspectRatio,
      maxRatio: maxAspectRatio,
    );

    final dx = (clamped.width - current.width).abs();
    final dy = (clamped.height - current.height).abs();
    if (dx <= 2.0 && dy <= 2.0) {
      _lastAcceptedSize = current;
      return;
    }

    _isApplyingClamp = true;
    _lastAcceptedSize = clamped;
    try {
      window.setSize(clamped.toNative(), false);
    } finally {
      Timer(const Duration(milliseconds: 80), () {
        _isApplyingClamp = false;
      });
    }
  }

  Future<bool> toggleFullScreen() async {
    try {
      final window = _window ?? WindowManager.instance.getCurrent();
      if (window == null) return false;
      final next = !window.isFullScreen;
      window.isFullScreen = next;
      return next;
    } catch (error) {
      debugPrint('WindowService toggleFullScreen warning: $error');
      return false;
    }
  }

  Future<void> close() async {
    try {
      final window = _window ?? WindowManager.instance.getCurrent();
      window?.close();
    } catch (error) {
      debugPrint('WindowService close warning: $error');
    }
  }

  void dispose() {
    _resizeDebounce?.cancel();
    _resizeDebounce = null;
    if (_window != null && _listenerId != null) {
      _window!.removeListener(_listenerId!);
      _listenerId = null;
    }
  }
}
