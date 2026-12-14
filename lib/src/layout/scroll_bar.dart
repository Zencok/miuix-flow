// Miuix Flutter 移植版 - ScrollBar
// 源自 compose-miuix-ui/miuix 的 ScrollBar.kt。
// 用 ScrollController 适配器、CustomPainter 和拖拽手势复刻浮动滚动条。
// SPDX-License-Identifier: Apache-2.0

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart'
    show DragStartBehavior, PointerDeviceKind, kPrimaryMouseButton;
import 'package:flutter/widgets.dart';

import '../theme/theme.dart';

/// 对应 Kotlin `ScrollBarAdapter`，统一适配 Flutter 的 [ScrollController]。
class MiuixScrollBarAdapter {
  const MiuixScrollBarAdapter(this.controller);

  final ScrollController controller;

  ScrollPosition? get _position =>
      controller.hasClients ? controller.position : null;
  double get scrollOffset => _position?.pixels ?? 0;
  double get viewportSize => _position?.viewportDimension ?? 0;
  double get contentSize => (_position?.maxScrollExtent ?? 0) + viewportSize;
  double get maxScrollOffset => math.max(0, contentSize - viewportSize);

  /// 立即滚动到指定内容偏移，并夹在有效范围内。
  void scrollTo(double offset) {
    final position = _position;
    if (position == null) return;
    position.jumpTo(offset.clamp(0.0, position.maxScrollExtent));
  }
}

/// 对应 Kotlin `ScrollBarColors`；null 表示 `Color.Unspecified`。
@immutable
class MiuixScrollBarColors {
  const MiuixScrollBarColors({this.thumbColor, this.trackColor});

  final Color? thumbColor;
  final Color? trackColor;
}

/// 对应 Kotlin `ScrollBarDefaults` 的默认值。
class MiuixScrollBarDefaults {
  MiuixScrollBarDefaults._();

  static const double thumbWidth = 3.64;
  static const double endPadding = 3.46;
  static const double thumbMinLength = 36;
  static const int fadeDelayMillis = 1000;
  static const int fadeDurationMillis = 500;
  static const double touchTargetWidth = 48;
  static const double dragThumbWidth = 6;
  static const double thumbAlpha = 0.1;
  static const double dragThumbAlpha = 0.3;
  static const int dragAnimationDurationMillis = 150;

  static const MiuixScrollBarColors colors = MiuixScrollBarColors();

  static MiuixScrollBarColors defaultColors(BuildContext context) => colors;
}

/// 对应 Kotlin `VerticalScrollBar` 的竖向滚动条。
class MiuixVerticalScrollBar extends StatelessWidget {
  const MiuixVerticalScrollBar({
    super.key,
    required this.adapter,
    this.reverseLayout = false,
    this.isFadeEnabled = true,
    this.interactive = true,
    this.trackPadding = EdgeInsets.zero,
    this.colors = MiuixScrollBarDefaults.colors,
    this.thumbWidth = MiuixScrollBarDefaults.thumbWidth,
    this.cornerRadius,
    this.thumbMinLength = MiuixScrollBarDefaults.thumbMinLength,
    this.endPadding = MiuixScrollBarDefaults.endPadding,
  });

  final MiuixScrollBarAdapter adapter;
  final bool reverseLayout;

  /// Fade after inactivity. Set to false to keep a scrollable track visible.
  final bool isFadeEnabled;

  /// Respond to hover, track clicks and thumb drags.
  final bool interactive;

  final EdgeInsets trackPadding;
  final MiuixScrollBarColors colors;
  final double thumbWidth;
  final double? cornerRadius;
  final double thumbMinLength;
  final double endPadding;

  @override
  Widget build(BuildContext context) => _MiuixScrollBar(
    adapter: adapter,
    vertical: true,
    reverseLayout: reverseLayout,
    isFadeEnabled: isFadeEnabled,
    interactive: interactive,
    trackPadding: trackPadding,
    colors: colors,
    thumbWidth: thumbWidth,
    cornerRadius: cornerRadius,
    thumbMinLength: thumbMinLength,
    endPadding: endPadding,
  );
}

/// 对应 Kotlin `HorizontalScrollBar` 的横向滚动条。
class MiuixHorizontalScrollBar extends StatelessWidget {
  const MiuixHorizontalScrollBar({
    super.key,
    required this.adapter,
    this.reverseLayout = false,
    this.isFadeEnabled = true,
    this.interactive = true,
    this.trackPadding = EdgeInsets.zero,
    this.colors = MiuixScrollBarDefaults.colors,
    this.thumbWidth = MiuixScrollBarDefaults.thumbWidth,
    this.cornerRadius,
    this.thumbMinLength = MiuixScrollBarDefaults.thumbMinLength,
    this.endPadding = MiuixScrollBarDefaults.endPadding,
  });

  final MiuixScrollBarAdapter adapter;
  final bool reverseLayout;

  /// Fade after inactivity. Set to false to keep a scrollable track visible.
  final bool isFadeEnabled;

  /// Respond to hover, track clicks and thumb drags.
  final bool interactive;

  final EdgeInsets trackPadding;
  final MiuixScrollBarColors colors;
  final double thumbWidth;
  final double? cornerRadius;
  final double thumbMinLength;
  final double endPadding;

  @override
  Widget build(BuildContext context) => _MiuixScrollBar(
    adapter: adapter,
    vertical: false,
    reverseLayout: reverseLayout,
    isFadeEnabled: isFadeEnabled,
    interactive: interactive,
    trackPadding: trackPadding,
    colors: colors,
    thumbWidth: thumbWidth,
    cornerRadius: cornerRadius,
    thumbMinLength: thumbMinLength,
    endPadding: endPadding,
  );
}

class _MiuixScrollBar extends StatefulWidget {
  const _MiuixScrollBar({
    required this.adapter,
    required this.vertical,
    required this.reverseLayout,
    required this.isFadeEnabled,
    required this.interactive,
    required this.trackPadding,
    required this.colors,
    required this.thumbWidth,
    required this.cornerRadius,
    required this.thumbMinLength,
    required this.endPadding,
  });

  final MiuixScrollBarAdapter adapter;
  final bool vertical;
  final bool reverseLayout;

  /// Fade after inactivity. Set to false to keep a scrollable track visible.
  final bool isFadeEnabled;

  /// Respond to hover, track clicks and thumb drags.
  final bool interactive;

  final EdgeInsets trackPadding;
  final MiuixScrollBarColors colors;
  final double thumbWidth;
  final double? cornerRadius;
  final double thumbMinLength;
  final double endPadding;

  @override
  State<_MiuixScrollBar> createState() => _MiuixScrollBarState();
}

class _MiuixScrollBarState extends State<_MiuixScrollBar>
    with TickerProviderStateMixin {
  late final AnimationController _highlight;
  late final AnimationController _opacity;
  double? _lengthTarget;
  Timer? _fadeTimer;
  bool _hovered = false;
  bool _dragging = false;
  bool _rtl = false;
  double _trackSize = 0;
  double _displayedLength = 0;
  double _unscrolledDragDistance = 0;

  @override
  void initState() {
    super.initState();
    _highlight = AnimationController(
      vsync: this,
      duration: const Duration(
        milliseconds: MiuixScrollBarDefaults.dragAnimationDurationMillis,
      ),
    );
    _opacity = AnimationController(
      value: widget.isFadeEnabled ? 0 : 1,
      vsync: this,
      duration: const Duration(
        milliseconds: MiuixScrollBarDefaults.fadeDurationMillis,
      ),
    );
    widget.adapter.controller.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(_MiuixScrollBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.adapter.controller != widget.adapter.controller) {
      oldWidget.adapter.controller.removeListener(_onScroll);
      widget.adapter.controller.addListener(_onScroll);
    }
    if (oldWidget.interactive && !widget.interactive && _highlighted) {
      _hovered = false;
      _dragging = false;
      _unscrolledDragDistance = 0;
      _highlight.value = 0;
      _scheduleFade();
    }
    if (oldWidget.isFadeEnabled != widget.isFadeEnabled) {
      if (!widget.isFadeEnabled) {
        _show();
      } else if (!_highlighted) {
        _scheduleFade();
      }
    }
  }

  bool get _highlighted => _hovered || _dragging;

  void _onScroll() {
    _show();
    if (!_highlighted) _scheduleFade();
    if (mounted) setState(() {});
  }

  void _show() {
    _fadeTimer?.cancel();
    _opacity.value = 1;
  }

  void _scheduleFade() {
    _fadeTimer?.cancel();
    if (!widget.isFadeEnabled || _opacity.value <= 0) return;
    _fadeTimer = Timer(
      const Duration(milliseconds: MiuixScrollBarDefaults.fadeDelayMillis),
      () => _opacity.animateTo(0, curve: Curves.fastOutSlowIn),
    );
  }

  void _setHovered(bool value) {
    if (!widget.interactive || _hovered == value) return;
    _hovered = value;
    _syncHighlight();
  }

  void _syncHighlight() {
    if (_highlighted) {
      _show();
      _highlight.animateTo(1, curve: Curves.fastOutSlowIn);
    } else {
      _highlight.animateTo(0, curve: Curves.fastOutSlowIn);
      _scheduleFade();
    }
    setState(() {});
  }

  double get _beforePadding =>
      widget.vertical ? widget.trackPadding.top : widget.trackPadding.left;
  double get _afterPadding =>
      widget.vertical ? widget.trackPadding.bottom : widget.trackPadding.right;

  _SliderGeometry get _geometry => _SliderGeometry(
    adapter: widget.adapter,
    trackSize: _trackSize,
    thumbSize: _displayedLength,
    reverseLayout: widget.reverseLayout != (!widget.vertical && _rtl),
  );

  double get _stripWidth =>
      math.max(widget.thumbWidth, MiuixScrollBarDefaults.dragThumbWidth) +
      2 * widget.endPadding;

  double _axis(Offset point) =>
      (widget.vertical ? point.dy : point.dx) - _beforePadding;

  bool _overTrack(Offset point, double extent) {
    final distance = widget.vertical
        ? (_rtl ? point.dx : extent - point.dx)
        : extent - point.dy;
    return distance <= _stripWidth &&
        _axis(point) >= 0 &&
        _axis(point) <= _trackSize &&
        widget.adapter.maxScrollOffset > 0 &&
        _trackSize > widget.thumbMinLength;
  }

  void _pressTrack(PointerDownEvent event, double extent) {
    if (event.kind != PointerDeviceKind.mouse ||
        event.buttons != kPrimaryMouseButton ||
        !_overTrack(event.localPosition, extent)) {
      return;
    }
    final geometry = _geometry;
    final axis = _axis(event.localPosition);
    if (geometry.scrollScale <= 0 ||
        (axis >= geometry.position &&
            axis <= geometry.position + geometry.thumbSize)) {
      return;
    }
    final travel = geometry.trackSize - geometry.thumbSize;
    final centered = (axis - geometry.thumbSize / 2).clamp(0.0, travel);
    widget.adapter.scrollTo(
      (geometry.reverseLayout ? travel - centered : centered) /
          geometry.scrollScale,
    );
  }

  void _startDrag(DragStartDetails _) {
    if (!widget.interactive) return;
    _dragging = true;
    _unscrolledDragDistance = 0;
    _syncHighlight();
  }

  void _drag(DragUpdateDetails details) {
    if (!_dragging) return;
    final delta = widget.vertical ? details.delta.dy : details.delta.dx;
    final geometry = _geometry;
    final maxPosition = widget.adapter.maxScrollOffset * geometry.scrollScale;
    final current = geometry.position;
    final target = (current + delta + _unscrolledDragDistance).clamp(
      0.0,
      math.max(0.0, maxPosition),
    );
    final sliderDelta = target - current;
    final raw = geometry.reverseLayout
        ? geometry.trackSize - geometry.thumbSize - (current + sliderDelta)
        : current + sliderDelta;
    if (geometry.scrollScale != 0) {
      widget.adapter.scrollTo(raw / geometry.scrollScale);
    }
    _unscrolledDragDistance += delta - sliderDelta;
  }

  void _endDrag([DragEndDetails? _]) {
    if (!_dragging) return;
    _dragging = false;
    _syncHighlight();
  }

  @override
  void dispose() {
    widget.adapter.controller.removeListener(_onScroll);
    _fadeTimer?.cancel();
    _highlight.dispose();
    _opacity.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _rtl = Directionality.of(context) == TextDirection.rtl;
    return IgnorePointer(ignoring: !widget.interactive, child: _buildBar());
  }

  Widget _buildBar() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossSize = widget.thumbWidth + widget.endPadding * 2;
        final width = widget.vertical
            ? math.min(crossSize, constraints.maxWidth)
            : constraints.maxWidth;
        final height = widget.vertical
            ? constraints.maxHeight
            : math.min(crossSize, constraints.maxHeight);
        _trackSize = math.max(
          0,
          (widget.vertical ? height : width) -
              (_beforePadding + _afterPadding).round(),
        );
        final content = widget.adapter.contentSize;
        final viewport = widget.adapter.viewportSize;
        final scrollable =
            content > viewport && _trackSize > widget.thumbMinLength;
        final minimum = math.min(widget.thumbMinLength, _trackSize);
        final target = scrollable
            ? math.max(minimum, _trackSize * viewport / content)
            : _trackSize;
        if (!scrollable ||
            _lengthTarget == null ||
            (target - _lengthTarget!).abs() >= 1) {
          _lengthTarget = target;
        }
        final baseColor =
            widget.colors.thumbColor ?? MiuixTheme.of(context).colors.onSurface;
        final defaultAlpha =
            widget.colors.thumbColor?.a ?? MiuixScrollBarDefaults.thumbAlpha;
        final dragAlpha =
            widget.colors.thumbColor?.a ??
            MiuixScrollBarDefaults.dragThumbAlpha;

        final extent = widget.vertical
            ? constraints.constrainWidth(width)
            : constraints.constrainHeight(height);
        return MouseRegion(
          opaque: false,
          hitTestBehavior: HitTestBehavior.translucent,
          onEnter: (event) =>
              _setHovered(_overTrack(event.localPosition, extent)),
          onHover: (event) =>
              _setHovered(_overTrack(event.localPosition, extent)),
          onExit: (_) => _setHovered(false),
          child: Listener(
            onPointerDown: (event) => _pressTrack(event, extent),
            child: GestureDetector(
              behavior: HitTestBehavior.deferToChild,
              dragStartBehavior: DragStartBehavior.down,
              onVerticalDragStart: widget.vertical ? _startDrag : null,
              onVerticalDragUpdate: widget.vertical ? _drag : null,
              onVerticalDragEnd: widget.vertical ? _endDrag : null,
              onVerticalDragCancel: widget.vertical ? _endDrag : null,
              onHorizontalDragStart: !widget.vertical ? _startDrag : null,
              onHorizontalDragUpdate: !widget.vertical ? _drag : null,
              onHorizontalDragEnd: !widget.vertical ? _endDrag : null,
              onHorizontalDragCancel: !widget.vertical ? _endDrag : null,
              child: SizedBox(
                width: width,
                height: height,
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(scrollable),
                  tween: Tween<double>(end: _lengthTarget),
                  duration: const Duration(milliseconds: 150),
                  curve: Curves.fastOutSlowIn,
                  builder: (context, length, _) {
                    _displayedLength = length.clamp(minimum, _trackSize);
                    return AnimatedBuilder(
                      animation: Listenable.merge([_highlight, _opacity]),
                      builder: (context, _) {
                        final animatedWidth =
                            widget.thumbWidth +
                            (MiuixScrollBarDefaults.dragThumbWidth -
                                    widget.thumbWidth) *
                                _highlight.value;
                        final alpha =
                            defaultAlpha +
                            (dragAlpha - defaultAlpha) * _highlight.value;
                        return CustomPaint(
                          painter: _ScrollBarPainter(
                            vertical: widget.vertical,
                            crossExtent: extent,
                            hoverWidth: _hovered ? _stripWidth : 0,
                            leftEdge: widget.vertical && _rtl,
                            geometry: _geometry,
                            beforePadding: _beforePadding,
                            afterPadding: _afterPadding,
                            thumbWidth: animatedWidth,
                            endPadding: widget.endPadding,
                            cornerRadius: widget.cornerRadius,
                            opacity: _opacity.value,
                            thumbColor: baseColor.withValues(
                              alpha: (alpha * _opacity.value).clamp(0.0, 1.0),
                            ),
                            trackColor: widget.colors.trackColor,
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// Snapshot the scroll metrics so the previous painter retains its own offset.
class _SliderGeometry {
  _SliderGeometry({
    required MiuixScrollBarAdapter adapter,
    required this.trackSize,
    required this.thumbSize,
    required this.reverseLayout,
  }) : maximum = adapter.maxScrollOffset,
       offset = adapter.scrollOffset;

  final double maximum;
  final double offset;
  final double trackSize;
  final double thumbSize;
  final bool reverseLayout;

  double get scrollScale => maximum > 0 ? (trackSize - thumbSize) / maximum : 0;
  double get position {
    final raw = offset.clamp(0.0, maximum) * scrollScale;
    return reverseLayout ? trackSize - thumbSize - raw : raw;
  }
}

class _ScrollBarPainter extends CustomPainter {
  const _ScrollBarPainter({
    required this.vertical,
    required this.hoverWidth,
    required this.crossExtent,
    required this.leftEdge,
    required this.geometry,
    required this.beforePadding,
    required this.afterPadding,
    required this.thumbWidth,
    required this.endPadding,
    required this.cornerRadius,
    required this.opacity,
    required this.thumbColor,
    required this.trackColor,
  });

  final bool vertical;
  final double hoverWidth;
  final double crossExtent;
  final bool leftEdge;
  final _SliderGeometry geometry;
  final double beforePadding;
  final double afterPadding;
  final double thumbWidth;
  final double endPadding;
  final double? cornerRadius;
  final double opacity;
  final Color thumbColor;
  final Color? trackColor;

  @override
  bool hitTest(Offset position) {
    // Only expand the hit area along the track while a mouse hovers there.
    if (geometry.scrollScale <= 0 || opacity <= 0) return false;
    final cross = vertical ? position.dx : position.dy;
    final distance = leftEdge ? cross : crossExtent - cross;
    final axis = (vertical ? position.dy : position.dx) - beforePadding;
    if (hoverWidth > 0 &&
        distance <= hoverWidth &&
        axis >= 0 &&
        axis <= geometry.trackSize) {
      return true;
    }
    return distance <= MiuixScrollBarDefaults.touchTargetWidth &&
        axis >= geometry.position &&
        axis <= geometry.position + geometry.thumbSize;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (geometry.maximum <= 0 ||
        geometry.trackSize == 0 ||
        opacity <= 0 ||
        geometry.thumbSize >= geometry.trackSize) {
      return;
    }
    final radius = Radius.circular(cornerRadius ?? thumbWidth / 2);
    final cross = vertical
        ? (leftEdge ? endPadding : size.width - thumbWidth - endPadding)
        : size.height - thumbWidth - endPadding;
    if (trackColor != null) {
      final rect = vertical
          ? Rect.fromLTWH(
              cross,
              beforePadding,
              thumbWidth,
              size.height - beforePadding - afterPadding,
            )
          : Rect.fromLTWH(
              beforePadding,
              cross,
              size.width - beforePadding - afterPadding,
              thumbWidth,
            );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, radius),
        Paint()
          ..color = trackColor!.withValues(
            alpha: (trackColor!.a * opacity).clamp(0.0, 1.0),
          ),
      );
    }
    final offset = beforePadding + geometry.position;
    final thumbRect = vertical
        ? Rect.fromLTWH(cross, offset, thumbWidth, geometry.thumbSize)
        : Rect.fromLTWH(offset, cross, geometry.thumbSize, thumbWidth);
    canvas.drawRRect(
      RRect.fromRectAndRadius(thumbRect, radius),
      Paint()..color = thumbColor,
    );
  }

  @override
  bool shouldRepaint(_ScrollBarPainter old) =>
      old.leftEdge != leftEdge ||
      old.vertical != vertical ||
      old.beforePadding != beforePadding ||
      old.afterPadding != afterPadding ||
      old.endPadding != endPadding ||
      old.cornerRadius != cornerRadius ||
      old.geometry.maximum != geometry.maximum ||
      old.geometry.position != geometry.position ||
      old.geometry.thumbSize != geometry.thumbSize ||
      old.thumbWidth != thumbWidth ||
      old.opacity != opacity ||
      old.thumbColor != thumbColor ||
      old.trackColor != trackColor;
}
