import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../config/app_constants.dart';
import '../config/app_theme.dart';
import '../providers/app_providers.dart';
import '../widgets/menu_button.dart';

/// Layar menu utama dengan tombol Play, Setting, dan Exit.
class MainMenuScreen extends ConsumerWidget {
  const MainMenuScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deckLoad = ref.watch(deckLoadProvider);
    final warningMessage = deckLoad.asData?.value.errorMessage;

    return Scaffold(
      body: DecoratedBox(
        decoration: AppTheme.tableBackgroundDecoration,
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AppConstants.appTitle.toUpperCase(),
                  style: AppTheme.titleStyle,
                ),
                const SizedBox(height: AppTheme.spaceSm),
                Container(
                  width: 96,
                  height: 1.5,
                  color: AppTheme.accent,
                ),
                const SizedBox(height: AppTheme.spaceXl),
                MenuButton(
                  label: 'Play',
                  isPrimary: true,
                  onPressed: () {
                    ref.read(activeScreenProvider.notifier).goTo(AppScreen.table);
                  },
                ),
                const SizedBox(height: AppTheme.spaceMd),
                MenuButton(
                  label: 'Setting',
                  onPressed: () {
                    ref.read(activeScreenProvider.notifier).goTo(AppScreen.settings);
                  },
                ),
                const SizedBox(height: AppTheme.spaceMd),
                MenuButton(
                  label: 'Exit',
                  onPressed: () {
                    ref.read(windowServiceProvider).close();
                  },
                ),
                if (warningMessage != null) ...[
                  const SizedBox(height: AppTheme.spaceLg),
                  Container(
                    constraints: const BoxConstraints(maxWidth: 460),
                    padding: const EdgeInsets.all(AppTheme.spaceMd),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(AppTheme.panelRadius),
                      border: Border.all(color: AppTheme.error),
                    ),
                    child: Text(
                      warningMessage,
                      style: AppTheme.captionStyle.copyWith(color: AppTheme.error),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
