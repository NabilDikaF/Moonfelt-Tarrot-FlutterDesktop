import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../config/app_constants.dart';
import '../config/app_theme.dart';
import '../providers/app_providers.dart';

/// Layar pengaturan v0.1 untuk `showMeaning`, `cardCount`, dan `showCardName`.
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
        body: DecoratedBox(
          decoration: AppTheme.tableBackgroundDecoration,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppTheme.spaceLg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Kembali ke Menu (Esc)',
                        onPressed: _backToMenu,
                        icon: const Icon(
                          Icons.arrow_back,
                          color: AppTheme.accent,
                        ),
                      ),
                      const SizedBox(width: AppTheme.spaceSm),
                      const Text('SETTING', style: AppTheme.headingStyle),
                    ],
                  ),
                  const SizedBox(height: AppTheme.spaceLg),
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Container(
                          padding: const EdgeInsets.all(AppTheme.spaceLg),
                          decoration: BoxDecoration(
                            color: AppTheme.surface,
                            borderRadius: BorderRadius.circular(
                              AppTheme.panelRadius,
                            ),
                            border: Border.all(color: AppTheme.accentMuted),
                          ),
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
                              const Divider(height: AppTheme.spaceLg),
                              _CardCountRow(
                                cardCount: settings.cardCount,
                                onSelected: notifier.setCardCount,
                              ),
                              const Divider(height: AppTheme.spaceLg),
                              _SettingToggleRow(
                                title: 'Tampilkan Nama Kartu',
                                subtitle:
                                    'Menampilkan caption nama di bawah kartu saat arti mati',
                                value: settings.showCardName,
                                onChanged: notifier.setShowCardName,
                              ),
                              const SizedBox(height: AppTheme.spaceLg),
                              Text(
                                'Tekan Esc untuk kembali ke menu utama.',
                                style: AppTheme.captionStyle,
                              ),
                            ],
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
        const SizedBox(width: AppTheme.spaceMd),
        Switch(
          value: value,
          activeThumbColor: AppTheme.cardBackBase,
          activeTrackColor: AppTheme.accent,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _CardCountRow extends StatelessWidget {
  const _CardCountRow({
    required this.cardCount,
    required this.onSelected,
  });

  final int cardCount;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Jumlah Kartu Dipilih', style: AppTheme.bodyStyle),
        const SizedBox(height: AppTheme.spaceXs),
        const Text(
          'Berlaku pada pembacaan berikutnya',
          style: AppTheme.captionStyle,
        ),
        const SizedBox(height: AppTheme.spaceMd),
        Wrap(
          spacing: AppTheme.spaceSm,
          children: [
            for (var n = AppConstants.minCardCount;
                n <= AppConstants.maxCardCount;
                n++)
              _CountChip(
                number: n,
                selected: n == cardCount,
                onTap: () => onSelected(n),
              ),
          ],
        ),
      ],
    );
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip({
    required this.number,
    required this.selected,
    required this.onTap,
  });

  final int number;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
      onTap: onTap,
      child: Container(
        width: 44,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppTheme.accent : AppTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
          border: Border.all(
            color: selected ? AppTheme.accent : AppTheme.accentMuted,
          ),
        ),
        child: Text(
          '$number',
          style: AppTheme.buttonTextStyle.copyWith(
            color: selected ? AppTheme.cardBackBase : AppTheme.textPrimary,
          ),
        ),
      ),
    );
  }
}
