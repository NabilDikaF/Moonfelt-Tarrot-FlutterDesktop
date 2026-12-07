import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../config/app_theme.dart';
import '../providers/app_providers.dart';
import '../widgets/app_back_button.dart';
import '../widgets/app_button.dart';
import '../widgets/glass_panel.dart';
import '../widgets/table_backdrop.dart';

/// Layar pertanyaan opsional sebelum masuk meja. Pertanyaan hanya hidup
/// di memori untuk sesi pembacaan ini dan tidak pernah disimpan ke disk.
class QuestionScreen extends ConsumerStatefulWidget {
  const QuestionScreen({super.key});

  @override
  ConsumerState<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends ConsumerState<QuestionScreen> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _backToMenu() {
    playUiClick(ref);
    ref.read(readingProvider.notifier).setPendingQuestion('');
    ref.read(activeScreenProvider.notifier).goTo(AppScreen.menu);
  }

  void _startReading() {
    playUiClick(ref);
    ref.read(readingProvider.notifier).setPendingQuestion(_controller.text);
    ref.read(activeScreenProvider.notifier).goTo(AppScreen.table);
  }

  void _skipQuestion() {
    playUiClick(ref);
    ref.read(readingProvider.notifier).setPendingQuestion('');
    ref.read(activeScreenProvider.notifier).goTo(AppScreen.table);
  }

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
      borderSide: const BorderSide(color: AppTheme.inputBorder),
    );
    final focusedBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
      borderSide: const BorderSide(color: AppTheme.inputFocusedBorder),
    );

    return Focus(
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
              padding: const EdgeInsets.fromLTRB(
                AppTheme.backButtonLeft,
                AppTheme.backButtonTop,
                AppTheme.backButtonLeft,
                AppTheme.spaceLg,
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
                          key: const Key('question_back_button'),
                          onPressed: _backToMenu,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 580),
                        child: GlassPanel(
                          padding: const EdgeInsets.all(AppTheme.spaceXl),
                          child: SingleChildScrollView(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'PERTANYAAN',
                                  style: AppTheme.headingStyle,
                                ),
                                const SizedBox(height: AppTheme.spaceSm),
                                const Text(
                                  'Apa yang ingin kamu tanyakan?',
                                  style: AppTheme.bodyStyle,
                                ),
                                const SizedBox(height: AppTheme.spaceXs),
                                const Text(
                                  'Opsional — kosongkan jika ingin langsung membaca. Tidak disimpan.',
                                  style: AppTheme.captionStyle,
                                ),
                                const SizedBox(height: AppTheme.spaceLg),
                                TextField(
                                  controller: _controller,
                                  autofocus: true,
                                  maxLength: 140,
                                  style: AppTheme.bodyStyle,
                                  cursorColor: AppTheme.accent,
                                  textInputAction: TextInputAction.done,
                                  onSubmitted: (_) => _startReading(),
                                  decoration: InputDecoration(
                                    hintText: 'Tulis pertanyaan singkat di sini...',
                                    hintStyle: AppTheme.captionStyle,
                                    filled: true,
                                    fillColor: AppTheme.inputFill,
                                    counterStyle: AppTheme.captionStyle,
                                    border: border,
                                    enabledBorder: border,
                                    focusedBorder: focusedBorder,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: AppTheme.spaceMd,
                                      vertical: AppTheme.spaceMd - 2,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: AppTheme.spaceLg),
                                Row(
                                  children: [
                                    AppButton(
                                      label: 'Mulai Baca',
                                      variant: AppButtonVariant.primary,
                                      size: AppButtonSize.medium,
                                      onPressed: _startReading,
                                    ),
                                    const SizedBox(width: AppTheme.spaceMd),
                                    AppButton(
                                      key: const Key('question_skip_button'),
                                      label: 'Lewati',
                                      variant: AppButtonVariant.subtle,
                                      size: AppButtonSize.medium,
                                      onPressed: _skipQuestion,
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
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
