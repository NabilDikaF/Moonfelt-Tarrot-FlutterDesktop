import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../config/app_theme.dart';

/// Panel kaca gelap (`#15181F` 70% + blur) dengan bayangan dua lapis tanpa garis tepi kaku.
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppTheme.spaceLg),
    this.borderRadius = AppTheme.panelRadius,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: AppTheme.panelShadows,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: AppTheme.glassBlurSigma,
            sigmaY: AppTheme.glassBlurSigma,
          ),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: radius,
              color: AppTheme.glassFill,
              // Pantulan halus dari lampu atas-tengah agar permukaan kaca terasa berdimensi.
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppTheme.glassHighlight, AppTheme.transparent],
                stops: [0.0, 0.35],
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
