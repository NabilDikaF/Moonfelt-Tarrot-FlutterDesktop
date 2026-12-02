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
    this.fillColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? fillColor;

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
          child: Stack(
            children: [
              Container(
                padding: padding,
                decoration: BoxDecoration(
                  borderRadius: radius,
                  color: fillColor ?? AppTheme.glassFill,
                ),
                child: child,
              ),
              // Garis highlight tipis 1 px di tepi atas untuk kesan ketebalan kaca.
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 1,
                child: IgnorePointer(
                  child: ColoredBox(color: AppTheme.glassTopHighlight),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
