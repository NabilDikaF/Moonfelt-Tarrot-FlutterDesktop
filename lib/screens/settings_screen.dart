import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../config/app_constants.dart';
import '../config/app_theme.dart';
import '../providers/app_providers.dart';
import '../widgets/app_button.dart';
import '../widgets/app_choice_chips.dart';
import '../widgets/app_toggle.dart';
import '../widgets/glass_panel.dart';
import '../widgets/table_backdrop.dart';

/// Layar pengaturan "Midnight Velvet" menggunakan `GlassPanel` dan komponen V2.
/// Perilaku tetap sama: menyimpan `showMeaning`, `cardCount`, `showCardName`,
/// serta `Esc` untuk kembali ke menu utama.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _backToMenu() {
    ref.read(activeScreenProvider.notifier).goTo(AppScreen.menu);
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final countOptions = [
      for (var n = AppConstants.minCardCount;
          n <= AppConstants.maxCardCount;
          n++)
        n,
    ];

    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: (_, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.escape) {
          _backToMenu();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Scaffold(
        body: TableBackdrop(
          showCornerOrnaments: true,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.tableCornerClearance,
                vertical: AppTheme.spaceLg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      AppButton(
                        label: 'Kembali',
                        leadingIcon: Icons.arrow_back,
                        variant: AppButtonVariant.subtle,
                        onPressed: _backToMenu,
                      ),
                      const SizedBox(width: AppTheme.spaceLg),
                      const Text('SETTING', style: AppTheme.headingStyle),
                    ],
                  ),
                  const SizedBox(height: AppTheme.spaceMd),
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 620),
                        child: GlassPanel(
                          padding: const EdgeInsets.all(AppTheme.spaceLg),
                          child: SingleChildScrollView(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _SettingToggleRow(
                                  title: 'Tampilkan Arti Kartu',
                                  subtitle: 'Teks arti tersedia mulai v0.2',
                                  value: settings.showMeaning,
                                  onChanged: notifier.setShowMeaning,
                                ),
                                const _SubtleSeparator(),
                                const Text(
                                  'Jumlah Kartu Dipilih',
                                  style: AppTheme.bodyStyle,
                                ),
                                const SizedBox(height: AppTheme.spaceXs),
                                const Text(
                                  'Berlaku pada pembacaan berikutnya',
                                  style: AppTheme.captionStyle,
                                ),
                                const SizedBox(height: AppTheme.spaceSm + 2),
                                AppChoiceChips<int>(
                                  options: countOptions,
                                  selected: settings.cardCount,
                                  labelBuilder: (n) => '$n',
                                  onSelected: notifier.setCardCount,
                                ),
                                const _SubtleSeparator(),
                                _SettingToggleRow(
                                  title: 'Tampilkan Nama Kartu',
                                  subtitle:
                                      'Menampilkan caption nama di bawah kartu saat arti mati',
                                  value: settings.showCardName,
                                  onChanged: notifier.setShowCardName,
                                ),
                                const SizedBox(height: AppTheme.spaceLg),
                                const Text(
                                  'Tekan Esc untuk kembali ke menu utama.',
                                  style: AppTheme.captionStyle,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingToggleRow extends StatelessWidget {
  const _SettingToggleRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTheme.bodyStyle),
              const SizedBox(height: AppTheme.spaceXs),
              Text(subtitle, style: AppTheme.captionStyle),
            ],
          ),
        ),
        const SizedBox(width: AppTheme.spaceLg),
        AppToggle(value: value, onChanged: onChanged),
      ],
    );
  }
}

class _SubtleSeparator extends StatelessWidget {
  const _SubtleSeparator();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: AppTheme.spaceMd),
      height: 1,
      color: AppTheme.glassHighlight,
    );
  }
}
