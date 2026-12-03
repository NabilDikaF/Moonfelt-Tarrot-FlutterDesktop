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
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final settingsPanel = ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 600),
                          child: GlassPanel(
                            padding: const EdgeInsets.all(AppTheme.spaceLg),
                            child: SingleChildScrollView(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _SettingToggleRow(
                                    title: 'Tampilkan Arti Kartu',
                                    subtitle:
                                        'Menampilkan panel arti di samping kartu saat dibuka',
                                    value: settings.showMeaning,
                                    onChanged: notifier.setShowMeaning,
                                  ),
                                  const _SubtleSeparator(),
                                  _LanguageRow(
                                    language: settings.language,
                                    onSelected: notifier.setLanguage,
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
                                  const _SubtleSeparator(),
                                  _SettingToggleRow(
                                    title: 'Mode Bersih',
                                    subtitle:
                                        'Sembunyikan UI dan kursor di meja saat diam',
                                    value: settings.cleanMode,
                                    onChanged: notifier.setCleanMode,
                                  ),
                                  const _SubtleSeparator(),
                                  _DelayStepperRow(
                                    delaySec: settings.cleanModeDelaySec,
                                    onChanged: notifier.setCleanModeDelaySec,
                                  ),
                                  const SizedBox(height: AppTheme.spaceMd),
                                  const Text(
                                    'Tekan Esc untuk kembali ke menu utama.',
                                    style: AppTheme.captionStyle,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );

                        final keybindsPanel = ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: const _KeybindsPanel(),
                        );

                        if (constraints.maxWidth >= 920) {
                          return Center(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Flexible(child: settingsPanel),
                                const SizedBox(width: AppTheme.spaceLg),
                                keybindsPanel,
                              ],
                            ),
                          );
                        }

                        return Center(
                          child: SingleChildScrollView(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                settingsPanel,
                                const SizedBox(height: AppTheme.spaceLg),
                                keybindsPanel,
                              ],
                            ),
                          ),
                        );
                      },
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
      margin: const EdgeInsets.symmetric(vertical: AppTheme.spaceSm + 2),
      height: 1,
      color: AppTheme.glassHighlight,
    );
  }
}

class _LanguageRow extends StatelessWidget {
  const _LanguageRow({
    required this.language,
    required this.onSelected,
  });

  final String language;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Bahasa Arti', style: AppTheme.bodyStyle),
              SizedBox(height: AppTheme.spaceXs),
              Text(
                'Mengubah nama dan teks arti kartu',
                style: AppTheme.captionStyle,
              ),
            ],
          ),
        ),
        const SizedBox(width: AppTheme.spaceLg),
        AppChoiceChips<String>(
          options: AppConstants.supportedLanguages,
          selected: language,
          labelBuilder: (lang) => lang.toUpperCase(),
          onSelected: onSelected,
        ),
      ],
    );
  }
}

class _DelayStepperRow extends StatelessWidget {
  const _DelayStepperRow({
    required this.delaySec,
    required this.onChanged,
  });

  final int delaySec;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final canDecrease = delaySec > AppConstants.minCleanModeDelaySec;
    final canIncrease = delaySec < AppConstants.maxCleanModeDelaySec;

    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Jeda Mode Bersih', style: AppTheme.bodyStyle),
              SizedBox(height: AppTheme.spaceXs),
              Text(
                'Detik tanpa aktivitas sebelum menyembunyikan UI (2–30)',
                style: AppTheme.captionStyle,
              ),
            ],
          ),
        ),
        const SizedBox(width: AppTheme.spaceLg),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _StepperButton(
              icon: Icons.remove,
              enabled: canDecrease,
              onTap: canDecrease ? () => onChanged(delaySec - 1) : null,
            ),
            SizedBox(
              width: 68,
              child: Text(
                '$delaySec dtk',
                textAlign: TextAlign.center,
                style: AppTheme.bodyStyle,
              ),
            ),
            _StepperButton(
              icon: Icons.add,
              enabled: canIncrease,
              onTap: canIncrease ? () => onChanged(delaySec + 1) : null,
            ),
          ],
        ),
      ],
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppTheme.choiceChipFill,
            borderRadius: BorderRadius.circular(AppTheme.cardRadius),
            border: Border.all(color: AppTheme.choiceChipBorder),
          ),
          child: Icon(
            icon,
            size: 18,
            color: enabled ? AppTheme.textPrimary : AppTheme.textDisabled,
          ),
        ),
      ),
    );
  }
}

class _KeybindsPanel extends StatelessWidget {
  const _KeybindsPanel();

  static const _bindings = <({String keys, String action})>[
    (keys: 'Space', action: 'Buka kartu berikutnya / lewati sebar'),
    (keys: 'R', action: 'Kocok ulang'),
    (keys: 'Esc', action: 'Kembali ke menu'),
    (keys: 'F11', action: 'Layar penuh (fullscreen)'),
    (keys: 'Roda / ↑ ↓ / PgUp–Dn', action: 'Scroll meja'),
  ];

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      padding: const EdgeInsets.all(AppTheme.spaceLg),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'KEYBINDS',
              style: AppTheme.labelStyle.copyWith(color: AppTheme.accent),
            ),
            const SizedBox(height: AppTheme.spaceMd),
            for (var i = 0; i < _bindings.length; i++) ...[
              if (i > 0) const SizedBox(height: AppTheme.spaceSm + 4),
              Row(
                children: [
                  Flexible(
                    flex: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spaceSm + 2,
                        vertical: AppTheme.spaceXs + 1,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.keycapFill,
                        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                        border: Border.all(color: AppTheme.keycapBorder),
                      ),
                      child: Text(
                        _bindings[i].keys,
                        style: AppTheme.keycapStyle,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTheme.spaceMd),
                  Expanded(
                    child: Text(
                      _bindings[i].action,
                      style: AppTheme.captionStyle.copyWith(
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
