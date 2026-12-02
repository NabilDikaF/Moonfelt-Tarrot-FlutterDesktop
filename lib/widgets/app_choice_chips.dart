import 'package:material_ui/material_ui.dart';

import '../config/animation_config.dart';
import '../config/app_theme.dart';

/// Pemilih opsi cekung tanpa garis tepi kaku; pilihan aktif menyala emas.
class AppChoiceChips<T> extends StatelessWidget {
  const AppChoiceChips({
    super.key,
    required this.options,
    required this.selected,
    required this.labelBuilder,
    required this.onSelected,
  });

  final List<T> options;
  final T selected;
  final String Function(T option) labelBuilder;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppTheme.spaceSm,
      runSpacing: AppTheme.spaceSm,
      children: [
        for (final option in options)
          _ChoiceChipItem(
            label: labelBuilder(option),
            isSelected: option == selected,
            onTap: () => onSelected(option),
          ),
      ],
    );
  }
}

class _ChoiceChipItem extends StatefulWidget {
  const _ChoiceChipItem({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  State<_ChoiceChipItem> createState() => _ChoiceChipItemState();
}

class _ChoiceChipItemState extends State<_ChoiceChipItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final selected = widget.isSelected;
    final bgColor = selected
        ? AppTheme.accent
        : (_hovered ? AppTheme.surfaceElevated : AppTheme.slotRecessedFill);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: AnimationConfig.hoverDuration,
          curve: AnimationConfig.curve,
          constraints: const BoxConstraints(minWidth: 46, minHeight: 42),
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.spaceMd - 2,
            vertical: AppTheme.spaceSm,
          ),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
            boxShadow: selected ? AppTheme.slotOccupiedShadows : const [],
          ),
          child: Text(
            widget.label,
            style: selected
                ? AppTheme.primaryButtonTextStyle.copyWith(fontSize: 15)
                : AppTheme.secondaryButtonTextStyle.copyWith(fontSize: 15),
          ),
        ),
      ),
    );
  }
}
