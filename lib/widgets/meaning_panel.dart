import 'package:material_ui/material_ui.dart';

import '../config/app_constants.dart';
import '../config/app_theme.dart';
import '../models/card_meaning.dart';
import '../models/tarot_card.dart';
import 'glass_panel.dart';

/// Panel kaca di sisi kanan pada mode arti ON yang menampilkan judul,
/// kata kunci, penanda orientasi, dan teks arti kartu aktif.
class MeaningPanel extends StatelessWidget {
  const MeaningPanel({
    super.key,
    required this.card,
    required this.displayName,
    required this.cardPosition,
    required this.totalCards,
    this.isReversed = false,
    this.language = AppConstants.defaultLanguage,
    this.meaning,
    this.maxHeight,
    this.scrollController,
  });

  final TarotCard card;
  final String displayName;
  final int cardPosition;
  final int totalCards;
  final bool isReversed;
  final String language;
  final CardMeaning? meaning;
  final double? maxHeight;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    final meaningText = meaning?.textForOrientation(isReversed: isReversed);

    final content = GlassPanel(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceLg + 4,
        vertical: AppTheme.spaceLg,
      ),
      child: SingleChildScrollView(
        controller: scrollController,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'KARTU $cardPosition / $totalCards',
                  key: const Key('meaning_card_indicator'),
                  style: AppTheme.meaningIndicatorStyle,
                ),
                if (isReversed) ...[
                  const SizedBox(width: AppTheme.spaceSm),
                  Container(
                    key: const Key('meaning_reversed_chip'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.accentSubtle,
                      borderRadius: BorderRadius.circular(
                        AppTheme.meaningKeywordRadius,
                      ),
                      border: Border.all(color: AppTheme.accent),
                    ),
                    child: Text(
                      AppConstants.reversedLabelForLanguage(
                        language,
                      ).toUpperCase(),
                      style: AppTheme.meaningReversedChipStyle,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppTheme.spaceXs + 2),
            Text(
              displayName,
              key: const Key('meaning_card_title'),
              style: AppTheme.meaningTitleStyle,
            ),
            if (meaning != null && meaning!.keywords.isNotEmpty) ...[
              const SizedBox(height: AppTheme.spaceSm + 4),
              Wrap(
                spacing: AppTheme.spaceSm,
                runSpacing: AppTheme.spaceXs + 2,
                children: [
                  for (final keyword in meaning!.keywords)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.choiceChipFill,
                        borderRadius: BorderRadius.circular(
                          AppTheme.meaningKeywordRadius,
                        ),
                        border: Border.all(color: AppTheme.keycapBorder),
                      ),
                      child: Text(
                        keyword,
                        style: AppTheme.meaningKeywordStyle,
                      ),
                    ),
                ],
              ),
            ],
            Container(
              margin: const EdgeInsets.symmetric(vertical: AppTheme.spaceSm + 4),
              height: 1,
              color: AppTheme.glassHighlight,
            ),
            if (meaningText != null)
              Text(
                meaningText,
                key: const Key('meaning_body_text'),
                style: AppTheme.meaningBodyStyle,
              )
            else
              const Text(
                'Teks arti tidak tersedia untuk kartu ini.',
                key: Key('meaning_fallback_text'),
                style: AppTheme.meaningFallbackStyle,
              ),
          ],
        ),
      ),
    );

    if (maxHeight != null) {
      return ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight!),
        child: content,
      );
    }
    return content;
  }
}
