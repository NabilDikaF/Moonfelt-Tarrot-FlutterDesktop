import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'config/app_constants.dart';
import 'config/app_theme.dart';
import 'providers/app_providers.dart';
import 'screens/main_menu_screen.dart';
import 'screens/question_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/table_screen.dart';

class MoonfeltApp extends ConsumerWidget {
  const MoonfeltApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final screen = ref.watch(activeScreenProvider);

    return MaterialApp(
      title: AppConstants.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      locale: const Locale('id'),
      supportedLocales: const [Locale('id'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: FocusScope(
        autofocus: true,
        onKeyEvent: (_, event) {
          if (event is KeyDownEvent &&
              event.logicalKey == LogicalKeyboardKey.f11) {
            ref.read(windowServiceProvider).toggleFullScreen();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: switch (screen) {
          AppScreen.menu => const MainMenuScreen(),
          AppScreen.settings => const SettingsScreen(),
          AppScreen.question => const QuestionScreen(),
          AppScreen.table => const TableScreen(),
        },
      ),
    );
  }
}
