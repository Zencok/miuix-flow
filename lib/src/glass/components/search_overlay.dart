// Adapted from compose-miuix-ui GlassSearchOverlay.kt
// Copyright 2026, compose-miuix-ui contributors
// SPDX-License-Identifier: Apache-2.0
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../blur/backdrop.dart';
import '../../blur/layer_backdrop.dart';
import '../decoration.dart';
import '../material.dart';
import '../shape.dart';
import '../style.dart';
import '../../icons/basic_icons.dart';
import '../../theme/theme.dart';
import 'glass.dart';
import 'top_app_bar.dart';
import '../../icons/icon.dart';

abstract final class MiuixGlassSearchOverlayDefaults {
  static const barHeight = 44.0,
      horizontalPadding = MiuixGlassTopAppBarDefaults.horizontalPadding,
      verticalPadding = 4.0,
      progressiveBlurOverhang = 24.0;
  static const bandHeight =
      barHeight + verticalPadding * 2 + progressiveBlurOverhang;
  static const duration = Duration(milliseconds: 400);
}

class _SearchCurve extends Curve {
  const _SearchCurve();
  @override
  double transformInternal(double t) {
    const omega = 2 * math.pi / .75, decay = -.98 * omega;
    final frequency = math.sqrt(omega * omega - decay * decay);
    return 1 +
        math.exp(decay * t) *
            (-math.cos(frequency * t) +
                decay / frequency * math.sin(frequency * t));
  }
}

/// Place above the page in a full-size Stack. Results extend under the bar.
class MiuixGlassSearchOverlay extends StatefulWidget {
  const MiuixGlassSearchOverlay({
    super.key,
    required this.expanded,
    required this.onDismissRequest,
    this.content,
    this.label = 'Search',
    this.scrollOffset = 0,
    this.scrollMaterialThreshold,
    this.topInset,
    this.searchTopPadding = 0,
    this.horizontalPadding = MiuixGlassSearchOverlayDefaults.horizontalPadding,
    this.blurEnabled = true,
    this.style,
    this.material,
    this.stroke,
    this.showStroke = true,
    this.shadow = MiuixGlassShadows.floating,
    this.searchIcon,
    this.closeIcon,
  });
  final bool expanded, blurEnabled, showStroke;
  final VoidCallback onDismissRequest;
  final Widget Function(BuildContext, String)? content;
  final String label;

  /// Logical pixels from the top of the results.
  final double scrollOffset, searchTopPadding, horizontalPadding;
  final double? scrollMaterialThreshold, topInset;
  final MiuixGlassStyle? style;
  final MiuixGlassMaterial? material;
  final MiuixGlassStroke? stroke;
  final MiuixGlassShadow? shadow;
  final Widget? searchIcon, closeIcon;

  @override
  State<MiuixGlassSearchOverlay> createState() => _SearchState();
}

class _SearchState extends State<MiuixGlassSearchOverlay>
    with TickerProviderStateMixin {
  final _query = TextEditingController();
  final _focus = FocusNode();
  final _backdrop = MiuixLayerBackdrop();
  late final _progress = AnimationController(
    vsync: this,
    value: widget.expanded ? 1 : 0,
  );
  late final _cancel = AnimationController(
    vsync: this,
    value: widget.expanded ? 1 : 0,
  );
  final _resultsKey = GlobalKey();
  bool _ready = MiuixGlassRendering.has('glass');
  bool get _glass => widget.blurEnabled && _ready;

  void _ensureLoaded() {
    if (_ready || !widget.blurEnabled || !widget.expanded) return;
    MiuixGlassRendering.load().then((_) {
      if (mounted && !_ready && MiuixGlassRendering.has('glass')) {
        setState(() => _ready = true);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _ensureLoaded();
    if (widget.expanded) _focus.requestFocus();
  }

  @override
  void didUpdateWidget(MiuixGlassSearchOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    _ensureLoaded();
    if (oldWidget.expanded == widget.expanded) return;

    _progress.animateTo(
      widget.expanded ? 1 : 0,
      duration: MiuixGlassSearchOverlayDefaults.duration,
      curve: const _SearchCurve(),
    );
    _cancel.animateTo(
      widget.expanded ? 1 : 0,
      duration: Duration(milliseconds: widget.expanded ? 250 : 150),
      curve: widget.expanded ? const Interval(.4, 1) : Curves.linear,
    );
    _query.clear();
    if (widget.expanded) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.expanded) _focus.requestFocus();
      });
    } else {
      _focus.unfocus();
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    _cancel.dispose();
    _query.dispose();
    _focus.dispose();
    _backdrop.dispose();
    super.dispose();
  }

  Widget _band(double inset) {
    final colors = MiuixTheme.of(context).colors;
    final surface = colors.surface;
    if (!_glass) {
      return LayoutBuilder(
        builder: (_, size) => DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [
                0,
                (inset / math.max(1, size.maxHeight)).clamp(0.0, .8),
                .82,
                1,
              ],
              colors: [
                surface,
                surface,
                surface.withValues(alpha: .85),
                surface.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      );
    }
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: MiuixGlassTopAppBarDefaults.bandBlurMask().createShader,
      child: MiuixGlass(
        backdrop: _backdrop,
        material: MiuixGlassTopAppBarDefaults.bandMaterial(
          colors.background.computeLuminance() < .5,
          MiuixGlassTopAppBarDefaults.progressiveBlurRadius,
        ),
        shape: const MiuixGlassShape(cornerRadius: 0),
        shading: false,
        child: ColoredBox(color: surface.withValues(alpha: .3)),
      ),
    );
  }

  Widget _pill(Widget child) {
    final colors = MiuixTheme.of(context).colors;
    final dark = colors.background.computeLuminance() < .5;
    final threshold = widget.scrollMaterialThreshold;
    final glass = _glass
        ? MiuixGlass(
            backdrop: _backdrop,
            shape: const MiuixGlassShape(cornerRadius: 22),
            style: widget.style,
            material:
                widget.material ?? MiuixGlassMaterials.puredThinGlass(dark),
            stroke: widget.showStroke
                ? widget.stroke ?? MiuixGlassStrokes.forTheme(dark)
                : null,
            shadow: widget.shadow,
            shading: false,
            child: const SizedBox.expand(),
          )
        : null;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (glass == null || threshold != null)
          DecoratedBox(
            decoration: ShapeDecoration(
              color: colors.surfaceContainerHigh,
              shape: const StadiumBorder(),
            ),
          ),
        if (glass != null)
          if (threshold == null)
            glass
          else
            AnimatedOpacity(
              duration: const Duration(milliseconds: 450),
              opacity: widget.expanded && widget.scrollOffset > threshold
                  ? 1
                  : 0,
              child: glass,
            ),
        child,
      ],
    );
  }

  Widget _bar(double t) {
    final theme = MiuixTheme.of(context);
    final c = theme.colors;
    final hint = c.onSurfaceContainerHigh;
    final local = MaterialLocalizations.of(context);

    final alpha = _cancel.value;
    final sigma = 50 * (1 - alpha) / MediaQuery.devicePixelRatioOf(context);
    Widget cancel = _pill(
      IconButton(
        padding: EdgeInsets.zero,
        tooltip: local.cancelButtonLabel,
        onPressed: widget.expanded ? widget.onDismissRequest : null,
        icon:
            widget.closeIcon ??
            MiuixIcon(
              vector: MiuixIcons.basic.close,
              size: 28,
              tint: c.onSurface,
            ),
      ),
    );
    if (_glass && alpha > 0 && alpha < 1) {
      cancel = ImageFiltered(
        imageFilter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: cancel,
      );
    }
    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: [
        PositionedDirectional(
          start: 0,
          top: 0,
          bottom: 0,
          end: 54 * t,
          child: _pill(
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  widget.searchIcon ??
                      MiuixIcon(
                        vector: MiuixIcons.basic.search,
                        size: 28,
                        tint: hint,
                      ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _query,
                      focusNode: _focus,
                      enabled: widget.expanded,
                      textInputAction: TextInputAction.done,
                      style: theme.textStyles.body1.copyWith(
                        color: c.onSurface,
                      ),
                      cursorColor: c.primary,
                      decoration: InputDecoration.collapsed(
                        hintText: widget.label,
                        hintStyle: theme.textStyles.body1.copyWith(color: hint),
                      ),
                    ),
                  ),
                  if (_query.text.isNotEmpty)
                    SizedBox.square(
                      dimension: 24,
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        tooltip: local.clearButtonTooltip,
                        onPressed: () {
                          _query.clear();
                          _focus.requestFocus();
                        },
                        icon: MiuixIcon(
                          vector: MiuixIcons.basic.searchCleanup,
                          size: 24,
                          tint: c.onSurfaceContainerHighest,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        PositionedDirectional(
          end: -66 * (1 - t),
          top: 0,
          bottom: 0,
          width: 44,
          child: Transform.scale(
            scale: t,
            child: Opacity(opacity: alpha, child: cancel),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final inset = widget.topInset ?? MediaQuery.paddingOf(context).top;
    final top = inset + math.max(0.0, widget.searchTopPadding);
    final surface = MiuixTheme.of(context).colors.surface;
    final scrolled =
        widget.scrollOffset * MediaQuery.devicePixelRatioOf(context) > .5;
    return PopScope(
      canPop: !widget.expanded,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && widget.expanded) widget.onDismissRequest();
      },
      child: AnimatedBuilder(
        animation: Listenable.merge([_progress, _cancel, _query]),
        child: ValueListenableBuilder<TextEditingValue>(
          valueListenable: _query,
          builder: (context, value, _) {
            final results = ColoredBox(
              key: _resultsKey,
              color: surface,
              child:
                  widget.content?.call(context, value.text) ??
                  const SizedBox.expand(),
            );
            return _glass
                ? MiuixLayerBackdropCapture(backdrop: _backdrop, child: results)
                : results;
          },
        ),
        builder: (context, results) {
          final t = _progress.value;
          if (!widget.expanded && t <= 1 / 255) return const SizedBox.shrink();
          return Focus(
            onKeyEvent: (_, event) {
              if (widget.expanded &&
                  event.logicalKey == LogicalKeyboardKey.escape &&
                  event is KeyUpEvent) {
                widget.onDismissRequest();
                return KeyEventResult.handled;
              }
              return KeyEventResult.ignored;
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _focus.unfocus,
              child: AbsorbPointer(
                absorbing: !widget.expanded,
                child: Opacity(
                  opacity: t,
                  child: Material(
                    type: MaterialType.transparency,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Positioned.fill(
                          bottom: MediaQuery.viewInsetsOf(context).bottom,
                          child: results!,
                        ),
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          height:
                              top + MiuixGlassSearchOverlayDefaults.bandHeight,
                          child: IgnorePointer(
                            child: AnimatedOpacity(
                              opacity: widget.expanded && scrolled ? 1 : 0,
                              duration: const Duration(milliseconds: 100),
                              child: _band(inset),
                            ),
                          ),
                        ),
                        Positioned(
                          top: top + 4 - inset * (1 - t),
                          left: widget.horizontalPadding,
                          right: widget.horizontalPadding,
                          height: 44,
                          child: _bar(t),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
