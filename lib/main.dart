import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'providers/app_providers.dart';
import 'services/license_service.dart';
import 'services/settings_service.dart';
import 'services/window_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerBundledFontLicenses();
  final windowService = WindowService();
  await windowService.initialize();
  final settingsService = SettingsService();
  final initialSettings = await settingsService.load();

  runApp(
    ProviderScope(
      overrides: [
        windowServiceProvider.overrideWithValue(windowService),
        settingsServiceProvider.overrideWithValue(settingsService),
        initialSettingsProvider.overrideWithValue(initialSettings),
      ],
      child: const MoonfeltApp(),
    ),
  );
}
