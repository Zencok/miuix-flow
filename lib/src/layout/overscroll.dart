// Adapted from OverscrollFactory.kt, compose-miuix-ui contributors.
// SPDX-License-Identifier: Apache-2.0
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../foundation/overscroll_motion.dart';
import 'pull_to_refresh.dart';

/// Applies edge resistance to one Flutter scrollable on [axis].
///
/// Leave the child's physics unset for full velocity handoff. Explicit
/// clamping keeps its own fling velocity but still releases the stretch.
/// Explicit bouncing physics handles its own overscroll instead.
/// Inside [MiuixPullToRefresh], a downward pull belongs to the refresh header.
class MiuixOverscroll extends StatefulWidget {
  const MiuixOverscroll({
    super.key,
    required this.child,
    this.axis = Axis.vertical,
    this.enabled = true,
    this.clipToBounds = true,
    this.onOffsetChanged,
  });

  final Widget child;
  final Axis axis;
  final bool enabled;
  final bool clipToBounds;

  /// Rounded display translation in logical pixels, positive down or right.
  final ValueChanged<double>? onOffsetChanged;

  @override
  State<MiuixOverscroll> createState() => _OverscrollState();
}

class _OverscrollState extends State<MiuixOverscroll>
    with SingleTickerProviderStateMixin {
  final _motion = OverscrollMotion();
  late final Ticker _ticker = createTicker(_tick);
  late _EdgePhysics _physics;
  final _translation = ValueNotifier<double>(0);
  Duration _last = Duration.zero;
  MiuixPullToRefreshController? _refresh;
  ScrollPosition? _position;
  double _ratio = 1;
  double _sign = 1;
  bool _reduce = false;
  bool _dragging = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _physics = _EdgePhysics(
      this,
      parent: ScrollConfiguration.of(context).getScrollPhysics(context),
    );
    final view = View.of(context);
    _ratio = view.devicePixelRatio;
    _motion.range = widget.axis == Axis.vertical
        ? view.physicalSize.height
        : view.physicalSize.width;
    _reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _refresh = MiuixPullToRefresh.maybeControllerOf(context);
  }

  @override
  void didUpdateWidget(MiuixOverscroll oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.axis != widget.axis || oldWidget.enabled != widget.enabled) {
      _ticker.stop();
      _motion.reset();
      _position = null;
      _dragging = false;
      if (_translation.value != 0) {
        _translation.value = 0;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _translation.value == 0) {
            widget.onOffsetChanged?.call(0);
          }
        });
      }
      final size = View.of(context).physicalSize;
      _motion.range = widget.axis == Axis.vertical ? size.height : size.width;
    }
  }

  bool get _refreshing =>
      widget.axis == Axis.vertical &&
      _refresh != null &&
      _refresh!.refreshState != MiuixRefreshState.idle;

  void _publish() {
    final next = _sign * _motion.offset.roundToDouble() / _ratio;
    if (next == _translation.value) return;
    _translation.value = next;
    widget.onOffsetChanged?.call(next);
  }

  void _tick(Duration elapsed) {
    final dt =
        (elapsed - _last).inMicroseconds / Duration.microsecondsPerSecond;
    _last = elapsed;
    if (_refreshing || _reduce) _motion.reset();
    _motion.step(dt);
    if (!_motion.rebounding) _ticker.stop();
    _publish();
  }

  void _settle() {
    if (_reduce || _refreshing) _motion.reset();
    if (_motion.rebounding && !_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
    _publish();
  }

  double _unwind(double delta) {
    if (_refreshing) return delta;
    _ticker.stop();
    final remaining = _motion.unwind(delta * _ratio);
    _publish();
    return remaining / _ratio;
  }

  double _release(double velocity) {
    _dragging = false;
    final remaining = _motion.release(-velocity * _ratio);
    _settle();
    return -remaining / _ratio;
  }

  bool _observe(ScrollNotification event) {
    if (!widget.enabled ||
        event.depth != 0 ||
        event.metrics.axis != widget.axis) {
      return false;
    }
    if (event is ScrollStartNotification) {
      _position = event.context
          ?.findAncestorStateOfType<ScrollableState>()
          ?.position;
      _sign = axisDirectionIsReversed(event.metrics.axisDirection) ? -1 : 1;
      _dragging = event.dragDetails != null;
    } else if (event is OverscrollNotification) {
      final delta = -event.overscroll;
      // The refresh listener is outside this widget and handles this same
      // notification after us. Yield even the first leading-edge delta.
      if (_refreshing ||
          (widget.axis == Axis.vertical &&
              _refresh != null &&
              delta * _sign > 0)) {
        return false;
      }
      if (event.dragDetails != null) {
        _ticker.stop();
        _motion.drag(delta * _ratio);
        _publish();
      } else if (event.velocity != 0 && !_motion.rebounding) {
        _motion.impact(-event.velocity * _ratio);
        _settle();
      }
    } else if (event is ScrollUpdateNotification &&
        event.dragDetails == null &&
        !_motion.rebounding &&
        _motion.offset != 0) {
      // An explicit ScrollPhysics can own the fling and skip our release hook.
      // Never leave the translated viewport pinned until that fling stops.
      _release(0);
    } else if (event is ScrollEndNotification) {
      if (!_motion.rebounding && _motion.offset != 0) _release(0);
      _dragging = false;
      _position = null;
    }
    return false;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _translation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final behavior = ScrollConfiguration.of(context);
    return NotificationListener<ScrollNotification>(
      onNotification: _observe,
      child: ScrollConfiguration(
        behavior: widget.enabled
            ? behavior.copyWith(overscroll: false, physics: _physics)
            : behavior,
        child: ValueListenableBuilder<double>(
          valueListenable: _translation,
          builder: (_, value, child) => Transform.translate(
            offset: widget.axis == Axis.vertical
                ? Offset(0, value)
                : Offset(value, 0),
            child: ClipRect(
              clipBehavior: widget.enabled && widget.clipToBounds
                  ? Clip.hardEdge
                  : Clip.none,
              child: child,
            ),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Only intercept the position that sent a depth-zero scroll start.
/// Nested scrollables still receive their own deltas.
class _EdgePhysics extends ScrollPhysics {
  static const _clamp = ClampingScrollPhysics();
  const _EdgePhysics(this.owner, {super.parent});
  final _OverscrollState owner;

  @override
  _EdgePhysics applyTo(ScrollPhysics? ancestor) =>
      _EdgePhysics(owner, parent: buildParent(ancestor));

  bool _owns(ScrollMetrics position) =>
      owner.mounted &&
      owner.widget.enabled &&
      identical(position, owner._position);

  @override
  double applyBoundaryConditions(ScrollMetrics position, double value) =>
      _owns(position)
      ? _clamp.applyBoundaryConditions(position, value)
      : super.applyBoundaryConditions(position, value);

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) =>
      _owns(position) && owner._dragging
      ? owner._unwind(offset)
      : super.applyPhysicsToUserOffset(position, offset);

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if (!_owns(position)) {
      return super.createBallisticSimulation(position, velocity);
    }
    if (owner._dragging) velocity = owner._release(velocity);
    return _clamp.createBallisticSimulation(position, velocity);
  }
}
