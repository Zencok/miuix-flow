// Adapted from GlassNavigationRail.kt, copyright 2026 compose-miuix-ui contributors.
// SPDX-License-Identifier: Apache-2.0
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';

import '../../blur/backdrop.dart';
import '../../foundation/content_color.dart';
import '../internal/animation.dart';
import '../internal/interactive.dart';
import '../decoration.dart';
import '../material.dart';
import '../motion.dart';
import '../navigation_geometry.dart';
import '../shape.dart';
import '../style.dart';
import '../../icons/basic_icons.dart';
import '../../theme/theme.dart';
import 'glass.dart';
import 'navigation_bar.dart';
import 'top_app_bar.dart';
import '../../icons/icon.dart';
import '../../navigation/top_app_bar.dart';

abstract final class MiuixGlassNavigationRailDefaults {
  static const expandedWidth = 250.0,
      margin = 12.0,
      collapsedHeight = MiuixGlassTopAppBarDefaults.buttonSize,
      collapsedTop =
          (MiuixTopAppBarDefaults.collapsedHeight - collapsedHeight) / 2;
  static const expandContentDescription = 'Expand navigation rail',
      collapseContentDescription = 'Collapse navigation rail';
}

/// Listen to progress to move page content clear of the expanding panel.
class MiuixGlassNavigationRailController extends ChangeNotifier {
  MiuixGlassNavigationRailController({bool initialExpanded = true})
    : _expanded = initialExpanded,
      _progress = initialExpanded ? 1 : 0;
  bool _expanded;
  bool get expanded => _expanded;
  set expanded(bool value) {
    if (value == _expanded) return;
    _expanded = value;
    notifyListeners();
  }

  double _progress, _start = 0, _width = 0;
  double get progress => _progress;
  double get collapsedStart => _start;
  double get collapsedWidth => _width;
  void _update(double progress, double start, double width) {
    if (_progress == progress && _start == start && _width == width) return;
    _progress = progress;
    _start = start;
    _width = width;
    notifyListeners();
  }
}

/// Full-viewport overlay. Secondary destinations follow primary indices.
class MiuixGlassNavigationRail extends StatefulWidget {
  const MiuixGlassNavigationRail({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
    this.secondaryItems = const [],
    this.controller,
    this.scrollController,
    this.showToggle = true,
    this.defaultWindowInsetsPadding = true,
    this.collapsedTop = MiuixGlassNavigationRailDefaults.collapsedTop,
    this.expandedWidth = MiuixGlassNavigationRailDefaults.expandedWidth,
    this.backdrop,
    this.style,
    this.material,
    this.alpha = 1,
    this.stroke,
    this.showStroke = true,
    this.shadow = MiuixGlassShadows.floating,
    this.selectedColor,
    this.unselectedColor,
    this.indicatorColor,
    this.indicatorPressedColor,
    this.labelStyle,
    this.expandContentDescription =
        MiuixGlassNavigationRailDefaults.expandContentDescription,
    this.collapseContentDescription =
        MiuixGlassNavigationRailDefaults.collapseContentDescription,
  });
  final List<MiuixGlassNavigationItem> items, secondaryItems;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final MiuixGlassNavigationRailController? controller;
  final ScrollController? scrollController;
  final bool showToggle, defaultWindowInsetsPadding, showStroke;
  final double collapsedTop, expandedWidth, alpha;
  final MiuixBackdrop? backdrop;
  final MiuixGlassStyle? style;
  final MiuixGlassMaterial? material;
  final MiuixGlassStroke? stroke;
  final MiuixGlassShadow? shadow;
  final Color? selectedColor,
      unselectedColor,
      indicatorColor,
      indicatorPressedColor;
  final TextStyle? labelStyle;
  final String expandContentDescription, collapseContentDescription;
  @override
  State<MiuixGlassNavigationRail> createState() => _RailState();
}

double _mix(double a, double b, double t) => lerpDouble(a, b, t)!;

class _RailState extends State<MiuixGlassNavigationRail>
    with TickerProviderStateMixin {
  final _local = MiuixGlassNavigationRailController();
  final _scroll = ScrollController();
  MiuixGlassNavigationRailController get _controller =>
      widget.controller ?? _local;
  ScrollController get _position => widget.scrollController ?? _scroll;
  late bool _expanded = _controller.expanded;
  AnimationController _clock() =>
      AnimationController.unbounded(vsync: this, value: _expanded ? 1 : 0);
  late final _morph = _clock(),
      _height = _clock(),
      _start = _clock(),
      _icon = _clock();
  final _rows = <AnimationController>[];
  int _lastPrimary = 0;
  int? _pointer, _pressed;
  double _origin = 0, _delta = 0, _step = 0;
  bool _changedSlot = false;
  bool get _reduce => MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  void _syncRows() {
    final count = widget.items.length + widget.secondaryItems.length + 1;
    while (_rows.length < count) {
      _rows.add(_clock());
    }
    while (_rows.length > count) {
      _rows.removeLast().dispose();
    }
    if (widget.selectedIndex >= 0 &&
        widget.selectedIndex < widget.items.length) {
      _lastPrimary = widget.selectedIndex;
    } else if (_lastPrimary >= widget.items.length) {
      _lastPrimary = 0;
    }
  }

  @override
  void initState() {
    super.initState();
    _syncRows();
    _controller.addListener(_change);
  }

  @override
  void didUpdateWidget(MiuixGlassNavigationRail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items.length != widget.items.length) {
      _pointer = null;
      _pressed = null;
    }
    _syncRows();
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _local).removeListener(_change);
      _controller.addListener(_change);
      _change();
    }
  }

  void _change() {
    if (_expanded == _controller.expanded) return;
    setState(() => _expanded = _controller.expanded);
    final target = _expanded ? 1.0 : 0.0;
    final reduce = _reduce;
    void tween(AnimationController c, int ms) {
      c.animateTo(
        target,
        duration: Duration(milliseconds: reduce ? 0 : ms),
        curve: Curves.fastOutSlowIn,
      );
    }

    void spring(AnimationController c, double stiffness, double ratio) {
      animateGlassTo(
        c,
        target,
        SpringDescription.withDampingRatio(
          mass: 1,
          stiffness: stiffness,
          ratio: ratio,
        ),
        disableAnimations: reduce,
      ).whenComplete(() {
        if (!c.isAnimating &&
            (c.value - target).abs() < .002 &&
            c.value != target) {
          c.value = target;
        }
      });
    }

    tween(_morph, 300);
    tween(_icon, _expanded ? 200 : 120);
    if (_expanded) {
      tween(_start, 300);
    } else {
      spring(_start, 200, .8);
    }
    spring(_height, _expanded ? 220 : 462.25, _expanded ? .83 : .97);
    for (var i = 0; i < _rows.length; i++) {
      final frequency = (_expanded ? 26.75 : 21.5) / (1 + .03 * i);
      spring(_rows[i], frequency * frequency, .97);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_change);
    _local.dispose();
    _scroll.dispose();
    for (final c in [_morph, _height, _start, _icon, ..._rows]) {
      c.dispose();
    }
    super.dispose();
  }

  void _release(PointerEvent event, bool commit) {
    if (_pointer != event.pointer) return;
    final index = _pressed;
    setState(() {
      _pointer = null;
      _pressed = null;
      _delta = 0;
    });
    if (commit && index != null) widget.onSelect(index);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();
    final theme = MiuixTheme.of(context);
    final style = widget.labelStyle ?? theme.textStyles.body1;
    final direction = Directionality.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final widths = widget.items.map((item) {
      final painter = TextPainter(
        text: TextSpan(
          text: item.label ?? '',
          style: DefaultTextStyle.of(context).style.merge(style),
        ),
        textDirection: direction,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final width =
          painter.width.ceilToDouble() + 34 + (item.badge == null ? 0 : 32);
      painter.dispose();
      return width;
    }).toList();
    final sum = widths.reduce((a, b) => a + b);
    final leading = widget.showToggle ? 52.0 : 8.0;
    final view = LayoutBuilder(
      builder: (context, box) {
        final width = box.hasBoundedWidth
            ? box.maxWidth
            : MediaQuery.sizeOf(context).width;
        final height = box.hasBoundedHeight
            ? box.maxHeight
            : MediaQuery.sizeOf(context).height;
        final capsule = math.min(
          width,
          math.min(sum + leading + 3, math.max(192.0, width - 162)),
        );
        final start = (width - capsule) / 2;
        final ratio = math.max(0.0, capsule - leading - 3) / sum;
        var x = leading;
        final slots = widths.map((w) {
          final slot = Rect.fromLTWH(x, 3, w * ratio, 38);
          x = slot.right;
          return slot;
        }).toList();
        final panelWidth = math.min(
          widget.expandedWidth,
          math.max(0.0, width - 24),
        );
        return SizedBox(
          width: width,
          height: height,
          child: AnimatedBuilder(
            animation: Listenable.merge([
              _morph,
              _height,
              _start,
              _icon,
              ..._rows,
              _position,
            ]),
            builder: (context, _) {
              final t = _morph.value;
              if (_controller.progress != t ||
                  _controller.collapsedStart != start ||
                  _controller.collapsedWidth != capsule) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) {
                    _controller._update(_morph.value, start, capsule);
                  }
                });
              }
              return Stack(
                children: [
                  PositionedDirectional(
                    start: _mix(start, 12, _start.value),
                    top: _mix(widget.collapsedTop, 4, t),
                    width: _mix(capsule, panelWidth, t),
                    height: _mix(44, math.max(44, height - 16), _height.value),
                    child: _panel(context, slots, panelWidth, style, direction),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
    return widget.defaultWindowInsetsPadding ? SafeArea(child: view) : view;
  }

  Widget _panel(
    BuildContext context,
    List<Rect> slots,
    double width,
    TextStyle style,
    TextDirection direction,
  ) {
    final theme = MiuixTheme.of(context);
    final dark = theme.colors.background.computeLuminance() < .5;
    final neutral = dark ? const Color(0xFFFFFFFF) : const Color(0xFF000000);
    final all = [...widget.items, ...widget.secondaryItems];
    final n = slots.length;
    final t = _morph.value;
    final offset = _position.hasClients ? _position.offset : 0.0;
    final settled =
        _expanded && t == 1 && _rows.every((row) => !row.isAnimating);
    double progress(int i) => _rows[i < n ? i : i + 1].value.clamp(0.0, 1.0);
    double top(int i) => 64.0 + i * 46 + (i >= n ? 17 : 0);
    Rect flight(Rect slot, double y, double f) => Rect.lerp(
      slot.translate(0, offset),
      Rect.fromLTWH(12, y, math.max(0, width - 24), 42),
      f,
    )!;
    Widget place(Rect r, Widget child, {Key? key}) => PositionedDirectional(
      key: key,
      start: r.left,
      top: r.top - 60 * t,
      width: r.width,
      height: r.height,
      child: child,
    );
    final selected = widget.selectedIndex;
    final target = _pressed ?? selected;
    final divider = _rows[n].value.clamp(0.0, 1.0);

    Widget indicator() {
      final source = slots[target < n ? target : _lastPrimary];
      final start = slots.first.left;
      final extent = slots.last.right - start;
      final dragging = _pressed != null && _delta != 0;
      final position = _origin + _delta;
      // Interpolate between item centres so a badge doesn't cause a width jump.
      var chipWidth = slots.first.width;
      for (var i = 1; dragging && i < n; i++) {
        final previous = slots[i - 1];
        final span = slots[i].center.dx - previous.center.dx;
        if (span <= 0) break;
        final fraction = ((position - previous.center.dx) / span).clamp(
          0.0,
          1.0,
        );
        chipWidth = _mix(previous.width, slots[i].width, fraction);
        if (fraction < 1) break;
      }
      final drag = dragging
          ? miuixGlassNavigationDragTarget(
              left: position - start - chipWidth / 2,
              width: chipWidth,
              containerWidth: extent,
              delta: _step,
              changedItem: _changedSlot,
              devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
            )
          : null;
      final color = _pressed != null
          ? (widget.indicatorPressedColor ??
                neutral.withValues(alpha: dark ? .26 : .16))
          : (widget.indicatorColor ??
                neutral.withValues(alpha: dark ? .12 : .06));
      return _RailEdges(
        left: drag?.left ?? source.left - start,
        right: drag?.right ?? source.right - start,
        following: drag?.following ?? false,
        builder: (left, right, child) {
          final bounds = miuixGlassNavigationIndicatorBounds(
            left,
            right,
            extent,
            0,
          );
          final slot = Rect.fromLTRB(
            start + bounds.dx,
            3,
            start + bounds.dy,
            41,
          );
          return place(flight(slot, top(target), progress(target)), child);
        },
        child: DecoratedBox(
          key: const ValueKey('miuix-rail-indicator'),
          decoration: ShapeDecoration(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
            color: color,
          ),
        ),
      );
    }

    Widget row(int i) {
      final item = all[i];
      final secondary = i >= n;
      final active =
          i == selected ||
          (!_expanded &&
              selected >= n &&
              selected < all.length &&
              i == _lastPrimary);
      final tint =
          (active ? widget.selectedColor : widget.unselectedColor) ??
          theme.colors.onSurface;
      final f = progress(i);
      final slot = slots[secondary ? n - 1 : i];
      final bounds = flight(slot, top(i), f);
      final interactive = _expanded || !secondary;
      final input = GlassInteractive(
        pointerInput: _expanded,
        selected: active,
        label: item.contentDescription,
        onTap: interactive ? () => widget.onSelect(i) : null,
        builder: (context, pressed, focused) => DecoratedBox(
          decoration: ShapeDecoration(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
              side: focused
                  ? BorderSide(color: theme.colors.primary, width: 2)
                  : BorderSide.none,
            ),
            color: pressed ? neutral.withValues(alpha: .1) : null,
          ),
          child: Opacity(
            opacity: _pressed == i ? .6 : 1,
            child: ClipRect(
              child: Stack(
                children: [
                  if (_icon.value > 0)
                    PositionedDirectional(
                      start: 12,
                      top: (bounds.height - 28) / 2,
                      width: 28,
                      height: 28,
                      child: Opacity(
                        opacity: _icon.value,
                        child: MiuixContentColor(
                          color: tint,
                          child: IconTheme.merge(
                            data: IconThemeData(color: tint, size: 28),
                            child: item.icon,
                          ),
                        ),
                      ),
                    ),
                  PositionedDirectional(
                    start: 48 * f,
                    end: 12 * f,
                    top: 0,
                    bottom: 0,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          fit: FlexFit.tight,
                          child: Align(
                            alignment: AlignmentDirectional(-f, 0),
                            child: Text(
                              item.label ?? '',
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                              style: style.copyWith(color: tint),
                            ),
                          ),
                        ),
                        if (item.badge != null)
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: math.min(
                                28,
                                math.max(0, bounds.width - 60 * f),
                              ),
                            ),
                            child: item.badge,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      return place(
        bounds,
        Opacity(
          opacity: secondary ? ((f - .35) / .65).clamp(0.0, 1.0) : 1,
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) {
              if (_expanded || secondary || _pointer != null) return;
              setState(() {
                _pointer = e.pointer;
                _pressed = i;
                _origin = slot.center.dx;
                _delta = 0;
              });
            },
            onPointerMove: (e) {
              if (_pointer != e.pointer) return;
              setState(() {
                _step = e.delta.dx * (direction == TextDirection.rtl ? -1 : 1);
                _delta += _step;
                final index = slots.indexWhere(
                  (slot) => _origin + _delta < slot.right,
                );
                final next = index < 0 ? n - 1 : index;
                _changedSlot = next != _pressed;
                _pressed = next;
              });
            },
            onPointerCancel: (e) => _release(e, false),
            onPointerUp: (e) => _release(e, true),
            child: input,
          ),
        ),
        key: ValueKey(i),
      );
    }

    return MiuixGlassPanel(
      backdrop: widget.backdrop,
      style: widget.style,
      material: widget.material ?? MiuixGlassMaterials.puredThinGlass(dark),
      shape: MiuixGlassShape(cornerRadius: _mix(22, 20, t)),
      alpha: widget.alpha,
      stroke: widget.showStroke
          ? (widget.stroke ?? MiuixGlassStrokes.forTheme(dark))
          : null,
      shadow: widget.shadow,
      shading: false,
      child: Stack(
        children: [
          Positioned.fill(
            top: 60 * t,
            child: SingleChildScrollView(
              controller: _position,
              physics: settled
                  ? const ClampingScrollPhysics()
                  : const NeverScrollableScrollPhysics(),
              child: SizedBox(
                height: top(all.length - 1) + 54 - 60 * t,
                child: Stack(
                  children: [
                    if (target >= 0 && target < all.length) indicator(),
                    if (all.length > n && divider > 0)
                      place(
                        flight(slots.last, top(n) - 29, divider),
                        Opacity(
                          opacity: divider,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              child: SizedBox(
                                height: 1,
                                width: double.infinity,
                                child: ColoredBox(
                                  color: theme.colors.dividerLine,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    for (int i = 0; i < all.length; i++)
                      if (i < n || progress(i) > 0) row(i),
                  ],
                ),
              ),
            ),
          ),
          if (widget.showToggle)
            PositionedDirectional(
              start: _mix(6, 16, t),
              top: 12 * t,
              width: 44,
              height: 44,
              child: GlassInteractive(
                label: _expanded
                    ? widget.collapseContentDescription
                    : widget.expandContentDescription,
                onTap: () => _controller.expanded = !_expanded,
                builder: (context, pressed, focused) => Center(
                  child: MiuixIcon(
                    vector: MiuixIcons.os4.sidebar,
                    size: 24,
                    tint: focused
                        ? theme.colors.primary
                        : theme.colors.onSurface.withValues(
                            alpha: pressed ? .6 : 1,
                          ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RailEdges extends StatefulWidget {
  const _RailEdges({
    required this.left,
    required this.right,
    required this.following,
    required this.builder,
    required this.child,
  });
  final double left, right;
  final bool following;
  final Widget Function(double, double, Widget) builder;
  final Widget child;
  @override
  State<_RailEdges> createState() => _RailEdgesState();
}

class _RailEdgesState extends State<_RailEdges> with TickerProviderStateMixin {
  late final _left = AnimationController.unbounded(
    vsync: this,
    value: widget.left,
  );
  late final _right = AnimationController.unbounded(
    vsync: this,
    value: widget.right,
  );

  @override
  void didUpdateWidget(_RailEdges oldWidget) {
    super.didUpdateWidget(oldWidget);
    void move(AnimationController edge, double target, bool leading) {
      animateGlassTo(
        edge,
        target,
        widget.following
            ? MiuixGlassMotion.navDragFollow
            : MiuixGlassMotion.edgeSpring(leading),
        disableAnimations:
            MediaQuery.maybeDisableAnimationsOf(context) ?? false,
      );
    }

    if (widget.left != oldWidget.left) {
      move(_left, widget.left, widget.left <= _left.value);
    }
    if (widget.right != oldWidget.right) {
      move(_right, widget.right, widget.right > _right.value);
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([_left, _right]),
    builder: (_, _) => widget.builder(_left.value, _right.value, widget.child),
  );

  @override
  void dispose() {
    _left.dispose();
    _right.dispose();
    super.dispose();
  }
}
