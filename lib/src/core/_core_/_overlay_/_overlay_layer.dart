part of '../core.dart';

/// Immutable snapshot driving a single [_FaOverlayView] instance.
final class _OverlayLayerState {
  final double opacity;
  final bool showLoadingIndicator;
  final bool subtleIndicator;
  final OverlayCursorStyle cursorStyle;
  final Duration scrimDelay;
  final Duration indicatorDelay;
  final Rect? Function()? resolveAllowedGlobalRect;
  final EdgeInsets cutoutPadding;
  final double cutoutBorderRadius;

  const _OverlayLayerState({
    required this.opacity,
    required this.showLoadingIndicator,
    required this.subtleIndicator,
    required this.cursorStyle,
    required this.scrimDelay,
    required this.indicatorDelay,
    required this.resolveAllowedGlobalRect,
    required this.cutoutPadding,
    required this.cutoutBorderRadius,
  });

  _OverlayLayerState copyWith({
    double? opacity,
    bool? showLoadingIndicator,
    bool? subtleIndicator,
    OverlayCursorStyle? cursorStyle,
    Duration? scrimDelay,
    Duration? indicatorDelay,
    Rect? Function()? resolveAllowedGlobalRect,
    bool clearResolver = false,
    EdgeInsets? cutoutPadding,
    double? cutoutBorderRadius,
  }) {
    return _OverlayLayerState(
      opacity: opacity ?? this.opacity,
      showLoadingIndicator: showLoadingIndicator ?? this.showLoadingIndicator,
      subtleIndicator: subtleIndicator ?? this.subtleIndicator,
      cursorStyle: cursorStyle ?? this.cursorStyle,
      scrimDelay: scrimDelay ?? this.scrimDelay,
      indicatorDelay: indicatorDelay ?? this.indicatorDelay,
      resolveAllowedGlobalRect: clearResolver
          ? null
          : (resolveAllowedGlobalRect ?? this.resolveAllowedGlobalRect),
      cutoutPadding: cutoutPadding ?? this.cutoutPadding,
      cutoutBorderRadius: cutoutBorderRadius ?? this.cutoutBorderRadius,
    );
  }
}

final class _CutoutRepaintNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

/// Safe no-op handle returned when no root [OverlayState] is available yet.
final class _NoopOverlayHandle implements FlutterArtistOverlayHandle {
  const _NoopOverlayHandle();

  @override
  bool get isActive => false;

  @override
  bool get hasCutout => false;

  @override
  void update({
    double? opacity,
    bool? showLoadingIndicator,
    bool? subtleIndicator,
    OverlayCursorStyle? cursorStyle,
    Duration? scrimDelay,
    Duration? indicatorDelay,
    EdgeInsets? cutoutPadding,
    double? cutoutBorderRadius,
  }) {}

  @override
  void setCutout(Rect? Function() resolveAllowedGlobalRect, {
    EdgeInsets? padding,
    double? borderRadius,
  }) {}

  @override
  void sealCutout() {}

  @override
  void notifyCutoutMoved() {}

  @override
  void remove() {}
}

/// Live handle backed by a single [OverlayEntry] and [ValueNotifier].
final class _MaterialOverlayHandle implements FlutterArtistOverlayHandle {
  final OverlayEntry _entry;
  final ValueNotifier<_OverlayLayerState> _stateNotifier;
  final _CutoutRepaintNotifier _cutoutRepaint;
  final void Function({required bool isCutout, required int delta})
  _onCountDelta;
  final void Function({required bool wasCutout, required bool isCutout})
  _onCutoutModeChanged;

  bool _isInserted;
  bool _hasCutout;
  bool _notifiersDisposed = false;

  _MaterialOverlayHandle({
    required OverlayEntry entry,
    required ValueNotifier<_OverlayLayerState> stateNotifier,
    required _CutoutRepaintNotifier cutoutRepaint,
    required bool hasCutout,
    required void Function({required bool isCutout, required int delta})
    onCountDelta,
    required void Function({required bool wasCutout, required bool isCutout})
    onCutoutModeChanged,
  })
      : _entry = entry,
        _stateNotifier = stateNotifier,
        _cutoutRepaint = cutoutRepaint,
        _hasCutout = hasCutout,
        _onCountDelta = onCountDelta,
        _onCutoutModeChanged = onCutoutModeChanged,
        _isInserted = true;

  @override
  bool get isActive => _isInserted;

  @override
  bool get hasCutout => _isInserted && _hasCutout;

  @override
  void update({
    double? opacity,
    bool? showLoadingIndicator,
    bool? subtleIndicator,
    OverlayCursorStyle? cursorStyle,
    Duration? scrimDelay,
    Duration? indicatorDelay,
    EdgeInsets? cutoutPadding,
    double? cutoutBorderRadius,
  }) {
    if (!_isInserted) return;
    _stateNotifier.value = _stateNotifier.value.copyWith(
      opacity: opacity,
      showLoadingIndicator: showLoadingIndicator,
      subtleIndicator: subtleIndicator,
      cursorStyle: cursorStyle,
      scrimDelay: scrimDelay,
      indicatorDelay: indicatorDelay,
      cutoutPadding: cutoutPadding,
      cutoutBorderRadius: cutoutBorderRadius,
    );
  }

  @override
  void setCutout(Rect? Function() resolveAllowedGlobalRect, {
    EdgeInsets? padding,
    double? borderRadius,
  }) {
    if (!_isInserted) return;
    if (!_hasCutout) {
      _hasCutout = true;
      _onCutoutModeChanged(wasCutout: false, isCutout: true);
    }
    _stateNotifier.value = _stateNotifier.value.copyWith(
      resolveAllowedGlobalRect: resolveAllowedGlobalRect,
      cutoutPadding: padding,
      cutoutBorderRadius: borderRadius,
    );
  }

  @override
  void sealCutout() {
    if (!_isInserted) return;
    if (_hasCutout) {
      _hasCutout = false;
      _onCutoutModeChanged(wasCutout: true, isCutout: false);
    }
    _stateNotifier.value = _stateNotifier.value.copyWith(clearResolver: true);
  }

  @override
  void notifyCutoutMoved() {
    if (!_isInserted || !_hasCutout) return;
    _cutoutRepaint.notify();
  }

  @override
  void remove() {
    // Track insertion explicitly instead of checking `entry.mounted`, so rapid
    // cancellations before the next frame never leave an orphaned shield.
    if (!_isInserted) return;
    _isInserted = false;
    _onCountDelta(isCutout: _hasCutout, delta: -1);
    _entry.remove();

    // Defer disposal until after the frame finishes unmounting the OverlayEntry
    // so listeners are never detached from an already-disposed notifier.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (_notifiersDisposed) return;
      _notifiersDisposed = true;
      _stateNotifier.dispose();
      _cutoutRepaint.dispose();
    });
  }
}

/// Unified root-overlay widget rendering:
/// 1. An optional even-odd cutout scrim (fading in after `scrimDelay`).
/// 2. A pointer shield keeping the native OS cursor and `TextFieldTapRegion`
///    active outside the optional cutout hole.
/// 3. A slim top-edge [LinearProgressIndicator] (no center spinner).
/// 4. An optional mouse-only follower widget offset beside the native cursor.
class _FaOverlayView extends StatefulWidget {
  final ValueListenable<_OverlayLayerState> stateListenable;
  final Listenable cutoutRepaint;

  const _FaOverlayView({
    required this.stateListenable,
    required this.cutoutRepaint,
  });

  @override
  State<_FaOverlayView> createState() => _FaOverlayViewState();
}

class _FaOverlayViewState extends State<_FaOverlayView> {
  static const Duration _fadeDuration = Duration(milliseconds: 120);

  late _OverlayLayerState _state;
  final ValueNotifier<Offset?> _pointerPosition = ValueNotifier<Offset?>(null);
  Timer? _scrimDelayTimer;
  Timer? _indicatorDelayTimer;
  bool _scrimRevealed = false;
  double _targetScrimOpacity = 0.0;
  bool _indicatorVisible = false;

  @override
  void initState() {
    super.initState();
    _state = widget.stateListenable.value;
    widget.stateListenable.addListener(_handleStateChanged);
    _syncTimersAndTargets(fromInit: true);
  }

  @override
  void didUpdateWidget(covariant _FaOverlayView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.stateListenable, widget.stateListenable)) {
      oldWidget.stateListenable.removeListener(_handleStateChanged);
      final _OverlayLayerState nextState = widget.stateListenable.value;
      if (!nextState.cursorStyle.hasFollower &&
          _pointerPosition.value != null) {
        _pointerPosition.value = null;
      }
      _state = nextState;
      widget.stateListenable.addListener(_handleStateChanged);
      _syncTimersAndTargets(fromInit: true);
    }
  }

  @override
  void dispose() {
    widget.stateListenable.removeListener(_handleStateChanged);
    _scrimDelayTimer?.cancel();
    _indicatorDelayTimer?.cancel();
    _pointerPosition.dispose();
    super.dispose();
  }

  void _handleStateChanged() {
    if (!mounted) return;
    final _OverlayLayerState nextState = widget.stateListenable.value;
    if (!nextState.cursorStyle.hasFollower && _pointerPosition.value != null) {
      _pointerPosition.value = null;
    }
    setState(() {
      _state = nextState;
      _syncTimersAndTargets(fromInit: false);
    });
  }

  void _updatePointerPosition(PointerEvent event) {
    if (!_state.cursorStyle.hasFollower) return;
    if (event.kind != PointerDeviceKind.mouse) {
      if (_pointerPosition.value != null) {
        _pointerPosition.value = null;
      }
      return;
    }
    _pointerPosition.value = event.localPosition;
  }

  void _syncTimersAndTargets({required bool fromInit}) {
    // 1. Scrim anti-flicker delay.
    if (_state.opacity <= 0.0) {
      _scrimDelayTimer?.cancel();
      _scrimDelayTimer = null;
      _scrimRevealed = false;
      _targetScrimOpacity = 0.0;
    } else if (_scrimRevealed) {
      _targetScrimOpacity = _state.opacity;
    } else if (_state.scrimDelay <= Duration.zero) {
      _scrimRevealed = true;
      _targetScrimOpacity = _state.opacity;
    } else {
      _targetScrimOpacity = 0.0;
      _scrimDelayTimer ??= Timer(_state.scrimDelay, () {
        _scrimDelayTimer = null;
        if (!mounted || _state.opacity <= 0.0) return;
        setState(() {
          _scrimRevealed = true;
          _targetScrimOpacity = _state.opacity;
        });
      });
    }

    // 2. Top progress bar anti-flicker delay.
    if (!_state.showLoadingIndicator) {
      _indicatorDelayTimer?.cancel();
      _indicatorDelayTimer = null;
      _indicatorVisible = false;
    } else if (_indicatorVisible) {
      // Keep visible seamlessly across phase updates.
    } else if (_state.indicatorDelay <= Duration.zero) {
      _indicatorVisible = true;
    } else {
      if (fromInit) {
        _indicatorVisible = false;
      }
      _indicatorDelayTimer ??= Timer(_state.indicatorDelay, () {
        _indicatorDelayTimer = null;
        if (!mounted || !_state.showLoadingIndicator) return;
        setState(() {
          _indicatorVisible = true;
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme
        .of(context)
        .colorScheme;

    return Stack(
      fit: StackFit.expand,
      children: [
        // 1. Even-odd cutout scrim (paints only, never participates in hit-test).
        TweenAnimationBuilder<double>(
          tween: Tween<double>(end: _targetScrimOpacity),
          duration: _fadeDuration,
          curve: Curves.easeOut,
          builder: (BuildContext context, double animatedOpacity, _) {
            return _CutoutScrim(
              color: colorScheme.scrim,
              opacity: animatedOpacity,
              resolveAllowedGlobalRect: _state.resolveAllowedGlobalRect,
              cutoutPadding: _state.cutoutPadding,
              cutoutBorderRadius: _state.cutoutBorderRadius,
              repaint: widget.cutoutRepaint,
            );
          },
        ),

        // 2. Pointer shield. Note: TextFieldTapRegion + MouseRegion + opaque
        //    Listener must NOT be wrapped by AbsorbPointer(absorbing: true),
        //    otherwise MouseTracker and EditableText's tap group are bypassed.
        ExcludeFocus(
          excluding: true,
          child: _CutoutPointerShield(
            resolveAllowedGlobalRect: _state.resolveAllowedGlobalRect,
            cutoutPadding: _state.cutoutPadding,
            cutoutBorderRadius: _state.cutoutBorderRadius,
            child: TextFieldTapRegion(
              child: MouseRegion(
                cursor: _state.cursorStyle.baseCursor,
                opaque: true,
                onEnter: _updatePointerPosition,
                onHover: _updatePointerPosition,
                onExit: (_) => _pointerPosition.value = null,
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: _updatePointerPosition,
                  onPointerMove: _updatePointerPosition,
                  onPointerUp: _updatePointerPosition,
                  onPointerCancel: (_) => _pointerPosition.value = null,
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
        ),

        // 3. Slim top-edge linear progress bar (never blocks hit-test or focus).
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: ExcludeFocus(
              excluding: true,
              child: SafeArea(
                bottom: false,
                child: _TopLinearProgressBar(
                  visible: _indicatorVisible,
                  subtle: _state.subtleIndicator,
                ),
              ),
            ),
          ),
        ),

        // 4. Optional cross-platform follower widget beside the native cursor.
        if (_state.cursorStyle.hasFollower)
          Positioned.fill(
            child: IgnorePointer(
              child: ExcludeFocus(
                excluding: true,
                child: LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    return _OverlayCursorFollower(
                      cursorStyle: _state.cursorStyle,
                      pointerPosition: _pointerPosition,
                      viewportSize: constraints.biggest,
                    );
                  },
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _OverlayCursorFollower extends StatelessWidget {
  final OverlayCursorStyle cursorStyle;
  final ValueListenable<Offset?> pointerPosition;
  final Size viewportSize;

  const _OverlayCursorFollower({
    required this.cursorStyle,
    required this.pointerPosition,
    required this.viewportSize,
  });

  @override
  Widget build(BuildContext context) {
    final (
    Size estimatedSize,
    Offset offset,
    Widget followerChild,
    ) = switch (cursorStyle) {
      SpinnerFollowerOverlayCursor(
          :final size,
          :final strokeWidth,
          :final color,
          :final trackColor,
          :final offset,
      ) =>
      (
      Size.square(size),
      offset,
      SizedBox(
        width: size,
        height: size,
        child: CircularProgressIndicator(
          strokeWidth: strokeWidth,
          color: color ?? Theme
              .of(context)
              .colorScheme
              .primary,
          backgroundColor: trackColor,
        ),
      ),
      ),
      CustomFollowerOverlayCursor(
          :final estimatedSize,
          :final offset,
          :final builder,
      ) =>
      (estimatedSize, offset, builder(context)),
      SystemOverlayCursor() =>
      (
      Size.zero,
      Offset.zero,
      const SizedBox.shrink(),
      ),
    };

    if (cursorStyle is SystemOverlayCursor) {
      return const SizedBox.shrink();
    }

    return ValueListenableBuilder<Offset?>(
      valueListenable: pointerPosition,
      child: followerChild,
      builder: (BuildContext context, Offset? pos, Widget? child) {
        if (pos == null || child == null) {
          return const SizedBox.shrink();
        }

        final double maxLeft = math.max(
          0.0,
          viewportSize.width - estimatedSize.width - 2,
        );
        final double maxTop = math.max(
          0.0,
          viewportSize.height - estimatedSize.height - 2,
        );

        double left = pos.dx + offset.dx;
        double top = pos.dy + offset.dy;
        if (left > maxLeft) {
          left = (pos.dx - estimatedSize.width - 6).clamp(0.0, maxLeft);
        }
        if (top > maxTop) {
          top = (pos.dy - estimatedSize.height - 6).clamp(0.0, maxTop);
        }

        return Stack(
          children: [Positioned(left: left, top: top, child: child)],
        );
      },
    );
  }
}

class _TopLinearProgressBar extends StatelessWidget {
  final bool visible;
  final bool subtle;

  const _TopLinearProgressBar({required this.visible, required this.subtle});

  @override
  Widget build(BuildContext context) {
    if (!visible) {
      return const SizedBox.shrink();
    }

    final ColorScheme colorScheme = Theme
        .of(context)
        .colorScheme;
    final double barHeight = subtle ? 2.0 : 3.0;
    final Color indicatorColor = subtle
        ? colorScheme.primary.withValues(alpha: 0.55)
        : colorScheme.primary;
    final Color trackColor = subtle
        ? colorScheme.primary.withValues(alpha: 0.12)
        : colorScheme.primary.withValues(alpha: 0.20);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      height: barHeight,
      alignment: Alignment.topCenter,
      child: LinearProgressIndicator(
        minHeight: barHeight,
        borderRadius: BorderRadius.zero,
        color: indicatorColor,
        backgroundColor: trackColor,
      ),
    );
  }
}

/// Transparent wrapper whose hit-test skips the rounded region returned
/// dynamically by [resolveAllowedGlobalRect].
class _CutoutPointerShield extends SingleChildRenderObjectWidget {
  final Rect? Function()? resolveAllowedGlobalRect;
  final EdgeInsets cutoutPadding;
  final double cutoutBorderRadius;

  const _CutoutPointerShield({
    required this.resolveAllowedGlobalRect,
    required this.cutoutPadding,
    required this.cutoutBorderRadius,
    required super.child,
  });

  @override
  _CutoutPointerShieldRenderBox createRenderObject(BuildContext context) {
    return _CutoutPointerShieldRenderBox(
      resolveAllowedGlobalRect: resolveAllowedGlobalRect,
      cutoutPadding: cutoutPadding,
      cutoutBorderRadius: cutoutBorderRadius,
    );
  }

  @override
  void updateRenderObject(BuildContext context,
      covariant _CutoutPointerShieldRenderBox renderObject,) {
    renderObject
      ..resolveAllowedGlobalRect = resolveAllowedGlobalRect
      ..cutoutPadding = cutoutPadding
      ..cutoutBorderRadius = cutoutBorderRadius;
  }
}

class _CutoutPointerShieldRenderBox extends RenderProxyBox {
  Rect? Function()? resolveAllowedGlobalRect;
  EdgeInsets cutoutPadding;
  double cutoutBorderRadius;

  _CutoutPointerShieldRenderBox({
    required this.resolveAllowedGlobalRect,
    required this.cutoutPadding,
    required this.cutoutBorderRadius,
  });

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!attached || !hasSize) {
      return false;
    }
    final Rect? allowedGlobalRect = resolveAllowedGlobalRect?.call();
    if (allowedGlobalRect != null) {
      final Rect holeRect = cutoutPadding.inflateRect(allowedGlobalRect);
      final RRect holeRRect = RRect.fromRectAndRadius(
        holeRect,
        Radius.circular(cutoutBorderRadius),
      );
      if (holeRRect.contains(localToGlobal(position))) {
        // Allow pointer events inside the active field to pass straight through.
        return false;
      }
    }
    return super.hitTest(result, position: position);
  }
}

/// Paints a translucent scrim over the entire viewport except the optional
/// rounded cutout hole resolved dynamically via [PathFillType.evenOdd].
class _CutoutScrim extends LeafRenderObjectWidget {
  final Color color;
  final double opacity;
  final Rect? Function()? resolveAllowedGlobalRect;
  final EdgeInsets cutoutPadding;
  final double cutoutBorderRadius;
  final Listenable? repaint;

  const _CutoutScrim({
    required this.color,
    required this.opacity,
    required this.resolveAllowedGlobalRect,
    required this.cutoutPadding,
    required this.cutoutBorderRadius,
    this.repaint,
  });

  @override
  _CutoutScrimRenderBox createRenderObject(BuildContext context) {
    return _CutoutScrimRenderBox(
      color: color,
      opacity: opacity,
      resolveAllowedGlobalRect: resolveAllowedGlobalRect,
      cutoutPadding: cutoutPadding,
      cutoutBorderRadius: cutoutBorderRadius,
      repaint: repaint,
    );
  }

  @override
  void updateRenderObject(BuildContext context,
      covariant _CutoutScrimRenderBox renderObject,) {
    renderObject
      ..color = color
      ..opacity = opacity
      ..resolveAllowedGlobalRect = resolveAllowedGlobalRect
      ..cutoutPadding = cutoutPadding
      ..cutoutBorderRadius = cutoutBorderRadius
      ..repaint = repaint;
  }
}

class _CutoutScrimRenderBox extends RenderBox {
  Color _color;
  double _opacity;
  Rect? Function()? _resolveAllowedGlobalRect;
  EdgeInsets _cutoutPadding;
  double _cutoutBorderRadius;
  Listenable? _repaint;

  _CutoutScrimRenderBox({
    required Color color,
    required double opacity,
    required Rect? Function()? resolveAllowedGlobalRect,
    required EdgeInsets cutoutPadding,
    required double cutoutBorderRadius,
    Listenable? repaint,
  })
      : _color = color,
        _opacity = opacity,
        _resolveAllowedGlobalRect = resolveAllowedGlobalRect,
        _cutoutPadding = cutoutPadding,
        _cutoutBorderRadius = cutoutBorderRadius,
        _repaint = repaint;

  set color(Color value) {
    if (_color == value) return;
    _color = value;
    markNeedsPaint();
  }

  set opacity(double value) {
    if (_opacity == value) return;
    _opacity = value;
    markNeedsPaint();
  }

  set resolveAllowedGlobalRect(Rect? Function()? value) {
    if (_resolveAllowedGlobalRect == value) return;
    _resolveAllowedGlobalRect = value;
    markNeedsPaint();
  }

  set cutoutPadding(EdgeInsets value) {
    if (_cutoutPadding == value) return;
    _cutoutPadding = value;
    markNeedsPaint();
  }

  set cutoutBorderRadius(double value) {
    if (_cutoutBorderRadius == value) return;
    _cutoutBorderRadius = value;
    markNeedsPaint();
  }

  set repaint(Listenable? value) {
    if (_repaint == value) return;
    if (attached) {
      _repaint?.removeListener(markNeedsPaint);
    }
    _repaint = value;
    if (attached) {
      _repaint?.addListener(markNeedsPaint);
    }
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _repaint?.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _repaint?.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  bool hitTestSelf(Offset position) => false;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_opacity <= 0.0 || size.isEmpty) {
      return;
    }

    final Paint paint = Paint()
      ..color = _color.withValues(alpha: _opacity.clamp(0.0, 1.0));
    final Rect fullRect = offset & size;
    final Rect? allowedGlobalRect = _resolveAllowedGlobalRect?.call();

    if (allowedGlobalRect == null) {
      context.canvas.drawRect(fullRect, paint);
      return;
    }

    final Rect localRect = Rect.fromPoints(
      globalToLocal(allowedGlobalRect.topLeft),
      globalToLocal(allowedGlobalRect.bottomRight),
    ).shift(offset);
    final Rect holeRect = _cutoutPadding.inflateRect(localRect);

    final Path path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(fullRect)
      ..addRRect(
        RRect.fromRectAndRadius(holeRect, Radius.circular(_cutoutBorderRadius)),
      );
    context.canvas.drawPath(path, paint);
  }
}
