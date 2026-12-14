// Adapted from compose-miuix-ui GlassCard.kt, Apache-2.0.
import 'package:flutter/widgets.dart';

import '../../foundation/pressable.dart';
import '../../theme/theme.dart';
import '../../layout/card.dart';

/// Scope shared by glass sheets and cards. A nested sheet owns its own fallback.
class GlassSheetCardScope extends InheritedWidget {
  const GlassSheetCardScope({
    super.key,
    required this.opaque,
    required super.child,
  });
  final bool opaque;
  @override
  bool updateShouldNotify(GlassSheetCardScope oldWidget) =>
      opaque != oldWidget.opaque;
}

abstract final class MiuixGlassCardDefaults {
  static const double cornerRadius = 20;
  static const insideMargin = MiuixCardDefaults.insideMargin;

  static Color color(BuildContext context) {
    final c = MiuixTheme.of(context).colors;
    if (context
            .dependOnInheritedWidgetOfExactType<GlassSheetCardScope>()
            ?.opaque ==
        true) {
      return c.surfaceContainer;
    }
    final dark = c.background.computeLuminance() < .5;
    if (c.isDynamicColor) {
      return Color.lerp(
        dark ? c.onSurfaceContainer : c.background,
        c.secondaryContainer,
        dark ? .30 : .32,
      )!.withValues(alpha: dark ? .12 : .62);
    }
    return (dark ? c.onSurfaceContainer : c.surfaceContainer).withValues(
      alpha: dark ? 20 / 255 : 140 / 255,
    );
  }

  static MiuixCardColors colors(BuildContext context) => MiuixCardColors(
    color: color(context),
    contentColor: MiuixTheme.of(context).colors.onSurfaceContainer,
  );
}

class MiuixGlassCard extends StatelessWidget {
  const MiuixGlassCard({
    super.key,
    this.cornerRadius = MiuixGlassCardDefaults.cornerRadius,
    this.insideMargin = MiuixGlassCardDefaults.insideMargin,
    this.colors,
    this.feedbackType = MiuixPressFeedbackType.none,
    this.onPressed,
    this.onLongPress,
    required this.child,
  });
  final double cornerRadius;
  final EdgeInsetsGeometry insideMargin;
  final MiuixCardColors? colors;
  final MiuixPressFeedbackType feedbackType;
  final VoidCallback? onPressed, onLongPress;
  final Widget child;
  @override
  Widget build(BuildContext context) => MiuixCard(
    cornerRadius: cornerRadius,
    insideMargin: insideMargin,
    colors: colors ?? MiuixGlassCardDefaults.colors(context),
    feedbackType: feedbackType,
    onPressed: onPressed,
    onLongPress: onLongPress,
    child: child,
  );
}
