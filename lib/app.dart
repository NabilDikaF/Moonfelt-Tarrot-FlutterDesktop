import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../config/app_constants.dart';
import '../config/app_theme.dart';
import '../providers/app_providers.dart';
import 'screens/main_menu_screen.dart';
import 'screens/settings_screen.dart';

class ArcanaTableApp extends ConsumerWidget {
  const ArcanaTableApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final screen = ref.watch(activeScreenProvider);

    return MaterialApp(
      title: AppConstants.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: switch (screen) {
        AppScreen.menu => const MainMenuScreen(),
        AppScreen.settings => const SettingsScreen(),
        AppScreen.table => const _TablePlaceholderScreen(),
      },
    );
  }
}

class _TablePlaceholderScreen extends ConsumerWidget {
  const _TablePlaceholderScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Focus(
      autofocus: true,
      onKeyEvent: (_, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.escape) {
          ref.read(activeScreenProvider.notifier).goTo(AppScreen.menu);
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Scaffold(
        body: DecoratedBox(
          decoration: AppTheme.tableBackgroundDecoration,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Meja Tarot', style: AppTheme.headingStyle),
                const SizedBox(height: AppTheme.spaceSm),
                Text(
                  'Tekan Esc untuk kembali ke menu.',
                  style: AppTheme.captionStyle,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
