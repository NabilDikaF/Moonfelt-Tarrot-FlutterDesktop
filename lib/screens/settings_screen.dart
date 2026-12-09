import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../config/app_constants.dart';
import '../config/app_theme.dart';
import '../providers/app_providers.dart';
import '../models/app_settings.dart';
import '../services/license_service.dart';
import '../widgets/app_back_button.dart';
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
  bool _showCredits = false;

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _backToMenu() {
    playUiClick(ref);
    ref.read(activeScreenProvider.notifier).goTo(AppScreen.menu);
  }

  void _openCredits() {
    playUiClick(ref);
    setState(() {
      _showCredits = true;
    });
  }

  void _closeCredits() {
    if (!_showCredits) return;
    playUiClick(ref);
    setState(() {
      _showCredits = false;
    });
    if (mounted && !_focusNode.hasFocus) {
      _focusNode.requestFocus();
    }
  }

  Future<void> _openOpenSourceLicenses() async {
    playUiClick(ref);
    registerBundledFontLicenses();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => const LicensePage(
          applicationName: AppConstants.appTitle,
          applicationLegalese: AppConstants.appLicenseLegalese,
        ),
      ),
    );
    if (mounted && !_focusNode.hasFocus) {
      _focusNode.requestFocus();
    }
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
          if (_showCredits) {
            _closeCredits();
          } else {
            _backToMenu();
          }
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Scaffold(
        body: TableBackdrop(
          showCornerOrnaments: true,
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, outerConstraints) {
                return Stack(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppTheme.backButtonLeft,
                        AppTheme.backButtonTop,
                        AppTheme.backButtonLeft,
                        AppTheme.spaceMd,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            height: AppTheme.buttonHeightSmall,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                AppBackButton(
                                  key: const Key('settings_back_button'),
                                  onPressed: _backToMenu,
                                ),
                                const SizedBox(width: AppTheme.spaceLg),
                                Text(
                                  'SETTING',
                                  style: AppTheme.headingStyle.copyWith(
                                    height: 1.0,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppTheme.spaceMd),
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final settingsPanel = ConstrainedBox(
                                  key: const Key('settings_main_panel'),
                                  constraints: const BoxConstraints(maxWidth: 600),
                                  child: GlassPanel(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppTheme.spaceLg,
                                      vertical: AppTheme.spaceMd + 2,
                                    ),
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
                                            onChanged: (v) {
                                              playUiClick(ref);
                                              notifier.setShowMeaning(v);
                                            },
                                          ),
                                          const _SubtleSeparator(),
                                          _LanguageRow(
                                            language: settings.language,
                                            onSelected: (lang) {
                                              playUiClick(ref);
                                              notifier.setLanguage(lang);
                                            },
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
                                            onSelected: (n) {
                                              playUiClick(ref);
                                              notifier.setCardCount(n);
                                            },
                                          ),
                                          const _SubtleSeparator(),
                                          _SettingToggleRow(
                                            title: 'Tampilkan Nama Kartu',
                                            subtitle:
                                                'Menampilkan caption nama di bawah kartu saat arti mati',
                                            value: settings.showCardName,
                                            onChanged: (v) {
                                              playUiClick(ref);
                                              notifier.setShowCardName(v);
                                            },
                                          ),
                                          const _SubtleSeparator(),
                                          _SettingToggleRow(
                                            title: 'Kartu Terbalik',
                                            subtitle:
                                                'Peluang 50% terbalik; berlaku pada pembacaan berikutnya',
                                            value: settings.allowReversed,
                                            onChanged: (v) {
                                              playUiClick(ref);
                                              notifier.setAllowReversed(v);
                                            },
                                          ),
                                          const _SubtleSeparator(),
                                          _SettingToggleRow(
                                            title: 'Mode Bersih',
                                            subtitle:
                                                'Sembunyikan UI dan kursor di meja saat diam',
                                            value: settings.cleanMode,
                                            onChanged: (v) {
                                              playUiClick(ref);
                                              notifier.setCleanMode(v);
                                            },
                                          ),
                                          const _SubtleSeparator(),
                                          _DelayStepperRow(
                                            delaySec: settings.cleanModeDelaySec,
                                            onChanged: (sec) {
                                              playUiClick(ref);
                                              notifier.setCleanModeDelaySec(sec);
                                            },
                                          ),
                                          const _SubtleSeparator(),
                                          _SettingToggleRow(
                                            title: 'Efek Suara',
                                            subtitle:
                                                'Suara kocok, sebar, buka kartu, pilih kartu, dan klik tombol',
                                            value: settings.sfxEnabled,
                                            onChanged: (v) {
                                              notifier.setSfxEnabled(v);
                                              if (v) {
                                                ref
                                                    .read(audioServiceProvider)
                                                    .playClick(
                                                      enabled: true,
                                                      volume: settings.sfxVolume,
                                                    );
                                              } else {
                                                ref
                                                    .read(audioServiceProvider)
                                                    .stop();
                                              }
                                            },
                                          ),
                                          const SizedBox(height: AppTheme.spaceXs),
                                          _VolumeSliderRow(
                                            volume: settings.sfxVolume,
                                            enabled: settings.sfxEnabled,
                                            onChanged: notifier.setSfxVolume,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );

                                final keybindsPanel = ConstrainedBox(
                                  key: const Key('settings_keybinds_panel'),
                                  constraints: const BoxConstraints(maxWidth: 420),
                                  child: const _KeybindsPanel(),
                                );

                                if (constraints.maxWidth >= 920) {
                                  return Center(
                                    child: SingleChildScrollView(
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Flexible(child: settingsPanel),
                                          const SizedBox(width: AppTheme.spaceLg),
                                          keybindsPanel,
                                        ],
                                      ),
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
                          const SizedBox(height: AppTheme.spaceSm),
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Tekan Esc untuk kembali ke menu utama.',
                                  style: AppTheme.captionStyle,
                                ),
                              ),
                              _FooterTextButton(
                                key: const Key('settings_credits_button'),
                                label: 'Kredit',
                                onTap: _openCredits,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (_showCredits)
                      _CreditsOverlay(
                        maxDialogHeight: outerConstraints.maxHeight * 0.84,
                        onOpenLicenses: _openOpenSourceLicenses,
                        onClose: _closeCredits,
                      ),
                  ],
                );
              },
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
      margin: const EdgeInsets.symmetric(vertical: AppTheme.spaceXs),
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

class _VolumeSliderRow extends StatelessWidget {
  const _VolumeSliderRow({
    required this.volume,
    required this.enabled,
    required this.onChanged,
  });

  final double volume;
  final bool enabled;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final percent = (AppSettings.clampSfxVolume(volume) * 100).round();

    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: Row(
        children: [
          const Text('Volume Suara', style: AppTheme.captionStyle),
          const SizedBox(width: AppTheme.spaceMd),
          Expanded(
            child: SizedBox(
              height: 28,
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 3,
                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                  overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                ),
                child: Slider(
                  key: const Key('sfx_volume_slider'),
                  value: AppSettings.clampSfxVolume(volume),
                  min: AppConstants.minSfxVolume,
                  max: AppConstants.maxSfxVolume,
                  divisions: 20,
                  activeColor: AppTheme.accent,
                  inactiveColor: AppTheme.toggleTrackOff,
                  onChanged: enabled ? onChanged : null,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppTheme.spaceSm),
          SizedBox(
            width: 40,
            child: Text(
              '$percent%',
              textAlign: TextAlign.right,
              style: AppTheme.captionStyle,
            ),
          ),
        ],
      ),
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

class _FooterTextButton extends StatefulWidget {
  const _FooterTextButton({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  State<_FooterTextButton> createState() => _FooterTextButtonState();
}

class _FooterTextButtonState extends State<_FooterTextButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.spaceSm,
            vertical: AppTheme.spaceXs,
          ),
          child: Text(
            widget.label,
            style: AppTheme.captionStyle.copyWith(
              color: _hovered ? AppTheme.accent : AppTheme.textPrimary,
              decoration: TextDecoration.underline,
              decorationColor: _hovered
                  ? AppTheme.accent
                  : AppTheme.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _CreditsOverlay extends StatelessWidget {
  const _CreditsOverlay({
    required this.maxDialogHeight,
    required this.onOpenLicenses,
    required this.onClose,
  });

  final double maxDialogHeight;
  final VoidCallback onOpenLicenses;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      key: const Key('credits_overlay'),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onClose,
        child: ColoredBox(
          key: const Key('credits_scrim'),
          color: AppTheme.dialogScrim,
          child: Center(
            child: GestureDetector(
              onTap: () {},
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: AppTheme.creditsDialogMaxWidth,
                  maxHeight: maxDialogHeight,
                ),
                child: GlassPanel(
                  padding: const EdgeInsets.all(AppTheme.spaceLg),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'KREDIT',
                        style: AppTheme.labelStyle.copyWith(
                          color: AppTheme.accent,
                        ),
                      ),
                      const SizedBox(height: AppTheme.spaceMd),
                      Flexible(
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (var i = 0;
                                  i < AppConstants.assetCreditsEntries.length;
                                  i++) ...[
                                if (i > 0)
                                  const SizedBox(height: AppTheme.spaceSm + 4),
                                Text(
                                  AppConstants.assetCreditsEntries[i].label
                                      .toUpperCase(),
                                  style: AppTheme.creditsLabelStyle,
                                ),
                                const SizedBox(height: AppTheme.spaceXs),
                                if (AppConstants
                                    .assetCreditsEntries[i].text.isNotEmpty)
                                  SelectableText(
                                    AppConstants.assetCreditsEntries[i].text,
                                    key: i == 0
                                        ? const Key('settings_credits_text')
                                        : Key('credits_entry_text_$i'),
                                    style: AppTheme.creditsBodyStyle,
                                  ),
                                if (AppConstants.assetCreditsEntries[i].url !=
                                    null) ...[
                                  if (AppConstants
                                      .assetCreditsEntries[i].text.isNotEmpty)
                                    const SizedBox(height: 2),
                                  SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: SelectableText(
                                      AppConstants.assetCreditsEntries[i].url!,
                                      key: Key('credits_url_$i'),
                                      maxLines: 1,
                                      style: AppTheme.creditsUrlStyle,
                                    ),
                                  ),
                                ],
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppTheme.spaceLg),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Tekan Esc untuk menutup',
                              style: AppTheme.captionStyle,
                            ),
                          ),
                          _FooterTextButton(
                            key: const Key('credits_oss_licenses_button'),
                            label: 'Lisensi sumber terbuka',
                            onTap: onOpenLicenses,
                          ),
                          const SizedBox(width: AppTheme.spaceMd),
                          AppButton(
                            key: const Key('credits_close_button'),
                            label: 'Tutup',
                            variant: AppButtonVariant.subtle,
                            size: AppButtonSize.medium,
                            onPressed: onClose,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
