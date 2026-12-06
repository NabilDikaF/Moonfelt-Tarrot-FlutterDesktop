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
    this.contentAlpha = 1.0,
    this.contentOffsetX = 0.0,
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
  final double contentAlpha;
  final double contentOffsetX;

  static Color _withAlpha(Color color, double factor) =>
      color.withValues(alpha: color.a * factor.clamp(0.0, 1.0));

  static TextStyle _fadeTextStyle(TextStyle style, double factor) =>
      style.copyWith(
        color: _withAlpha(style.color ?? AppTheme.textPrimary, factor),
      );

  @override
  Widget build(BuildContext context) {
    final alpha = contentAlpha.clamp(0.0, 1.0);
    final meaningText = meaning?.textForOrientation(isReversed: isReversed);

    final innerColumn = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'KARTU $cardPosition / $totalCards',
              key: const Key('meaning_card_indicator'),
              style: _fadeTextStyle(AppTheme.meaningIndicatorStyle, alpha),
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
                  color: _withAlpha(AppTheme.accentSubtle, alpha),
                  borderRadius: BorderRadius.circular(
                    AppTheme.meaningKeywordRadius,
                  ),
                  border: Border.all(
                    color: _withAlpha(AppTheme.accent, alpha),
                  ),
                ),
                child: Text(
                  AppConstants.reversedLabelForLanguage(
                    language,
                  ).toUpperCase(),
                  style: _fadeTextStyle(
                    AppTheme.meaningReversedChipStyle,
                    alpha,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppTheme.spaceXs + 2),
        Text(
          displayName,
          key: const Key('meaning_card_title'),
          style: _fadeTextStyle(AppTheme.meaningTitleStyle, alpha),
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
                    color: _withAlpha(AppTheme.choiceChipFill, alpha),
                    borderRadius: BorderRadius.circular(
                      AppTheme.meaningKeywordRadius,
                    ),
                    border: Border.all(
                      color: _withAlpha(AppTheme.keycapBorder, alpha),
                    ),
                  ),
                  child: Text(
                    keyword,
                    style: _fadeTextStyle(AppTheme.meaningKeywordStyle, alpha),
                  ),
                ),
            ],
          ),
        ],
        Container(
          margin: const EdgeInsets.symmetric(vertical: AppTheme.spaceSm + 4),
          height: 1,
          color: _withAlpha(AppTheme.glassHighlight, alpha),
        ),
        if (meaningText != null)
          Text(
            meaningText,
            key: const Key('meaning_body_text'),
            style: _fadeTextStyle(AppTheme.meaningBodyStyle, alpha),
          )
        else
          Text(
            'Teks arti tidak tersedia untuk kartu ini.',
            key: const Key('meaning_fallback_text'),
            style: _fadeTextStyle(AppTheme.meaningFallbackStyle, alpha),
          ),
      ],
    );

    final content = GlassPanel(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceLg + 4,
        vertical: AppTheme.spaceLg,
      ),
      child: SingleChildScrollView(
        controller: scrollController,
        child: contentOffsetX != 0.0
            ? Transform.translate(
                offset: Offset(contentOffsetX, 0),
                child: innerColumn,
              )
            : innerColumn,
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
