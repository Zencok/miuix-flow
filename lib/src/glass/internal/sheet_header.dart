import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

class SheetHeaderScope extends InheritedWidget {
  const SheetHeaderScope({
    super.key,
    required this.color,
    required this.blur,
    required super.child,
  });
  final Color color;
  final bool blur;

  @override
  bool updateShouldNotify(SheetHeaderScope oldWidget) =>
      color != oldWidget.color || blur != oldWidget.blur;
}

class GlassSheetLayout extends StatefulWidget {
  const GlassSheetLayout({
    super.key,
    required this.header,
    required this.body,
    required this.scope,
  });
  final Widget header;
  final Widget body;
  final SheetHeaderScope scope;

  @override
  State<GlassSheetLayout> createState() => _GlassSheetLayoutState();
}

class _GlassSheetLayoutState extends State<GlassSheetLayout> {
  bool _scrolled = false;
  BuildContext? _source;

  @override
  void didUpdateWidget(GlassSheetLayout oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_scrolled && oldWidget.body != widget.body) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scrolled && _source?.mounted != true) {
          setState(() => _scrolled = false);
          _source = null;
        }
      });
    }
  }

  bool _observe(ScrollMetrics metrics, int depth, BuildContext? source) {
    if (depth == 0 && metrics.axis == Axis.vertical) {
      _source = source;
      final next =
          metrics.extentBefore * View.of(context).devicePixelRatio > .5;
      if (_scrolled != next) setState(() => _scrolled = next);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    // Paint the header last so its overhang samples the scrolling body.
    verticalDirection: VerticalDirection.up,
    children: [
      Flexible(
        child: NotificationListener<ScrollMetricsNotification>(
          onNotification: (event) =>
              _observe(event.metrics, event.depth, event.context),
          child: NotificationListener<ScrollNotification>(
            onNotification: (event) =>
                _observe(event.metrics, event.depth, event.context),
            child: widget.body,
          ),
        ),
      ),
      Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            bottom: -24,
            child: IgnorePointer(
              child: SheetHeaderBand(scope: widget.scope, visible: _scrolled),
            ),
          ),
          widget.header,
        ],
      ),
    ],
  );
}

class SheetHeaderBand extends StatelessWidget {
  const SheetHeaderBand({
    super.key,
    required this.scope,
    required this.visible,
  });
  final SheetHeaderScope scope;
  final bool visible;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: visible ? 1 : 0),
    duration: const Duration(milliseconds: 100),
    builder: (_, value, _) => LayoutBuilder(
      builder: (_, constraints) {
        final fraction = (1 - 24 / constraints.maxHeight).clamp(0.0, .9);
        final gradient = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: scope.blur
              ? const [0, .25, .5, .75, .9, 1]
              : [0, fraction * .75, fraction, 1],
          colors: scope.blur
              ? [
                  for (final a in const [.5, .44, .32, .16, .05, 0.0])
                    scope.color.withValues(alpha: a),
                ]
              : [
                  scope.color,
                  scope.color,
                  scope.color.withValues(alpha: .85),
                  scope.color.withValues(alpha: 0),
                ],
        );
        final tint = DecoratedBox(
          decoration: BoxDecoration(gradient: gradient),
        );
        if (!scope.blur || value <= .001) {
          return Opacity(opacity: value, child: value > .001 ? tint : null);
        }
        // A ShaderMask or Opacity above BackdropFilter would isolate the
        // backdrop in an empty saveLayer. Mask the filtered layer itself.
        return ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 32, sigmaY: 32),
                child: CustomPaint(
                  foregroundPainter: _BandMask(value),
                  child: ColoredBox(color: scope.color.withValues(alpha: .2)),
                ),
              ),
              Opacity(opacity: value, child: tint),
            ],
          ),
        );
      },
    ),
  );
}

class _BandMask extends CustomPainter {
  const _BandMask(this.alpha);
  final double alpha;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final color = const Color(0xffffffff).withValues(alpha: alpha);
    canvas.drawRect(
      rect,
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color, color, const Color(0x00ffffff)],
          stops: const [0, .75, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_BandMask oldDelegate) => oldDelegate.alpha != alpha;
}
