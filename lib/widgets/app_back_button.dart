import 'package:material_ui/material_ui.dart';

import 'app_button.dart';

/// Tombol kembali standar yang dipakai seragam di layar Setting, Pertanyaan, dan Meja.
class AppBackButton extends StatelessWidget {
  const AppBackButton({
    super.key,
    required this.onPressed,
  });

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return AppButton(
      label: 'Kembali',
      leadingIcon: Icons.arrow_back,
      variant: AppButtonVariant.subtle,
      size: AppButtonSize.small,
      onPressed: onPressed,
    );
  }
}
