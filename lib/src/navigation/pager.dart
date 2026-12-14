// Copyright 2026, compose-miuix-ui contributors
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Native leaves snapping and wheel handling to Flutter. Cross-axis keeps
/// vertical gestures in the page and applies Miuix horizontal snapping.
enum MiuixPagerInterceptionMode { native, crossAxis }

/// PagerGestureUtils uses logical pixels for distance and velocity.
class MiuixPagerPhysics extends ScrollPhysics {
  const MiuixPagerPhysics({super.parent});
  static const navigationSpring = SpringDescription(
    mass: 1,
    stiffness: 322.2,
    damping: 32.31,
  );

  @override
  MiuixPagerPhysics applyTo(ScrollPhysics? ancestor) =>
      MiuixPagerPhysics(parent: buildParent(ancestor));

  @override
  bool get allowSelectionEdgeScrolling => false;

  @override
  bool get allowImplicitScrolling => false;

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if (position.outOfRange) {
      return super.createBallisticSimulation(position, velocity);
    }
    final fraction = position is PageMetrics ? position.viewportFraction : 1.0;
    final stride = position.viewportDimension * fraction;
    if (stride <= 0) return null;
    final origin = position.minScrollExtent;
    final page = (position.pixels - origin) / stride;
    final target = velocity > 400
        ? page.ceil()
        : velocity < -400
        ? page.floor()
        : page.round();
    final end = (origin + target * stride).clamp(
      origin,
      position.maxScrollExtent,
    );
    if (end == position.pixels) return null;
    return ScrollSpringSimulation(
      navigationSpring,
      position.pixels,
      end,
      velocity,
      tolerance: Tolerance(
        distance: .5 / position.devicePixelRatio,
        velocity: toleranceFor(position).velocity,
      ),
    );
  }
}

class _NavigationCurve extends Curve {
  static final _motion = SpringSimulation(
    MiuixPagerPhysics.navigationSpring,
    0,
    1,
    0,
  );
  static const duration = Duration(milliseconds: 600);
  const _NavigationCurve();
  @override
  double transformInternal(double t) =>
      _motion.x(t * duration.inMilliseconds / 1000);
}

extension MiuixPagerNavigation on PageController {
  /// Animate a laid-out pager. An interrupting gesture owns the final offset.
  Future<void> springAnimateToPage(int target) async {
    if (target < 0 || positions.length != 1 || !position.hasContentDimensions) {
      return;
    }
    final stride = position.viewportDimension * viewportFraction;
    if (stride <= 0) return;
    final extent = position.maxScrollExtent - position.minScrollExtent;
    if (target > (extent / stride).round()) return;
    await animateToPage(
      target,
      duration: _NavigationCurve.duration,
      curve: const _NavigationCurve(),
    );
  }
}

/// A horizontal pager. PageView owns the gesture arena and semantics so that
/// descendants can retain horizontal gestures and vertical fling velocity.
class MiuixPager extends StatefulWidget {
  const MiuixPager({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.controller,
    this.reverse = false,
    this.onPageChanged,
    this.interceptionMode = MiuixPagerInterceptionMode.crossAxis,
    this.onTriggered,
  }) : assert(itemCount >= 0);

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final PageController? controller;
  final bool reverse;
  final ValueChanged<int>? onPageChanged;
  final MiuixPagerInterceptionMode interceptionMode;

  /// Called once per accepted horizontal touch drag, never for wheel or tab changes.
  final VoidCallback? onTriggered;

  @override
  State<MiuixPager> createState() => _MiuixPagerState();
}

class _MiuixPagerState extends State<MiuixPager> {
  late PageController _controller = widget.controller ?? PageController();

  @override
  void didUpdateWidget(MiuixPager oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      if (oldWidget.controller == null) _controller.dispose();
      _controller = widget.controller ?? PageController();
    }
  }

  @override
  void dispose() {
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  bool _dragging = false;
  bool _observe(ScrollNotification event) {
    if (event.depth != 0 || event.metrics.axis != Axis.horizontal) return false;
    if (event is ScrollEndNotification || event is ScrollStartNotification) {
      _dragging = false;
    }
    if (event is ScrollUpdateNotification &&
        event.dragDetails != null &&
        !_dragging) {
      _dragging = true;
      widget.onTriggered?.call();
    }
    return false;
  }

  void _wheel(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || _controller.positions.length != 1) {
      return;
    }
    final modifiers = ScrollConfiguration.of(context).pointerAxisModifiers;
    final swap =
        event.kind == PointerDeviceKind.mouse &&
        HardwareKeyboard.instance.logicalKeysPressed.any(modifiers.contains);
    final delta = swap ? event.scrollDelta.dy : event.scrollDelta.dx;
    if (delta == 0) return;
    final position = _controller.position;
    final step = position.axisDirection == AxisDirection.left ? -1 : 1;
    final target = _controller.page!.round() + delta.sign.toInt() * step;
    if (target < 0 || target >= widget.itemCount) {
      // Don't let a trailing pixel wheel tick interrupt the last half-page.
      if (position.isScrollingNotifier.value && _controller.page! % 1 != 0) {
        GestureBinding.instance.pointerSignalResolver.register(event, (_) {});
      }
      return;
    }
    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      _controller.springAnimateToPage(target);
    });
  }

  @override
  Widget build(BuildContext context) {
    final crossAxis =
        widget.interceptionMode == MiuixPagerInterceptionMode.crossAxis;
    return NotificationListener<ScrollNotification>(
      onNotification: crossAxis ? _observe : null,
      child: PageView.builder(
        pageSnapping: !crossAxis,
        physics: crossAxis ? const MiuixPagerPhysics() : null,
        key: ObjectKey(_controller),
        controller: _controller,
        reverse: widget.reverse,
        onPageChanged: widget.onPageChanged,
        itemCount: widget.itemCount,
        // Register after descendants but before PageView's pixel wheel handler.
        // Keep the same parent when switching modes to retain page state.
        itemBuilder: (context, index) => Listener(
          behavior: HitTestBehavior.opaque,
          onPointerSignal: crossAxis ? _wheel : null,
          child: widget.itemBuilder(context, index),
        ),
      ),
    );
  }
}
