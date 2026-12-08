import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../config/app_constants.dart';
import '../config/app_theme.dart';
import '../providers/app_providers.dart';
import '../widgets/app_button.dart';
import '../widgets/glass_panel.dart';
import '../widgets/menu_ornament.dart';
import '../widgets/table_backdrop.dart';

/// Layar menu utama asimetris "Midnight Velvet":
/// kiri judul Cinzel dan daftar tombol rata kiri; kanan ornamen selestial berputar pelan.
class MainMenuScreen extends ConsumerWidget {
  const MainMenuScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deckLoad = ref.watch(deckLoadProvider);
    final warningMessage = deckLoad.asData?.value.errorMessage;

    return Scaffold(
      body: TableBackdrop(
        showCornerOrnaments: true,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isCompact = constraints.maxWidth < 1050;
              final horizontalPadding = isCompact
                  ? AppTheme.spaceXl
                  : AppTheme.space2xl * 1.5;
              final titleStyle = isCompact
                  ? AppTheme.displayStyle.copyWith(fontSize: 40)
                  : AppTheme.displayStyle;
              final ornamentSize = math
                  .min(
                    constraints.maxWidth * 0.44,
                    constraints.maxHeight * 0.78,
                  )
                  .clamp(240.0, 520.0);

              return Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: horizontalPadding,
                  vertical: AppTheme.spaceXl,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      flex: 5,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 56,
                                height: 2,
                                color: AppTheme.accent,
                              ),
                              const SizedBox(height: AppTheme.spaceMd),
                              Text(
                                AppConstants.appTitle.toUpperCase(),
                                style: titleStyle,
                              ),
                              const SizedBox(height: AppTheme.spaceXl),
                              AppButton(
                                key: const Key('menu_play_button'),
                                label: 'Play',
                                variant: AppButtonVariant.primary,
                                size: AppButtonSize.large,
                                width: 240,
                                onPressed: () {
                                  playUiClick(ref);
                                  ref
                                      .read(activeScreenProvider.notifier)
                                      .goTo(AppScreen.question);
                                },
                              ),
                              const SizedBox(height: AppTheme.spaceMd),
                              AppButton(
                                label: 'Setting',
                                variant: AppButtonVariant.secondary,
                                size: AppButtonSize.large,
                                width: 240,
                                alignment: Alignment.centerLeft,
                                onPressed: () {
                                  playUiClick(ref);
                                  ref
                                      .read(activeScreenProvider.notifier)
                                      .goTo(AppScreen.settings);
                                },
                              ),
                              const SizedBox(height: AppTheme.spaceSm),
                              AppButton(
                                label: 'Exit',
                                variant: AppButtonVariant.secondary,
                                size: AppButtonSize.large,
                                width: 240,
                                alignment: Alignment.centerLeft,
                                onPressed: () {
                                  playUiClick(ref);
                                  ref.read(windowServiceProvider).close();
                                },
                              ),
                              if (warningMessage != null) ...[
                                const SizedBox(height: AppTheme.spaceLg),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 420,
                                  ),
                                  child: GlassPanel(
                                    padding: const EdgeInsets.all(
                                      AppTheme.spaceMd,
                                    ),
                                    child: Text(
                                      warningMessage,
                                      style: AppTheme.captionStyle.copyWith(
                                        color: AppTheme.error,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppTheme.spaceLg),
                    Expanded(
                      flex: 5,
                      child: Center(
                        child: MenuOrnament(size: ornamentSize),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
