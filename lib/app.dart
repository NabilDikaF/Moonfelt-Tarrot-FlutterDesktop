import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'config/app_constants.dart';
import 'config/app_theme.dart';
import 'providers/app_providers.dart';
import 'screens/main_menu_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/table_screen.dart';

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
        AppScreen.table => const TableScreen(),
      },
    );
  }
}
