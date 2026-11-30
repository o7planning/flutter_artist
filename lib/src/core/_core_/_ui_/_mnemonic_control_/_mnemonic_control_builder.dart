part of '../../core.dart';


/// Builder widget extending [_ContextProviderView] so [MnemonicControl] is
/// observed by [_FlutterArtistNavigatorObserver] alongside other views.
class MnemonicControlBuilder extends _ContextProviderView {
  final String mnemonicKey;
  final String? tooltip;
  final Widget Function() build;

  @override
  final MnemonicControlConfig config;

  const MnemonicControlBuilder({
    super.key,
    required super.ownerClassInstance,
    required super.description,
    required this.mnemonicKey,
    this.tooltip,
    required this.build,
    MnemonicControlConfig? config,
  }) : config = config ?? const MnemonicControlConfig();

  @override
  State<StatefulWidget> createState() {
    return _MnemonicControlBuilderState();
  }
}

class _MnemonicControlBuilderState
    extends _ContextProviderViewState<MnemonicControlBuilder>
    with TickerProviderStateMixin {
  final GlobalKey _childSubtreeKey = GlobalKey(
    debugLabel: 'MnemonicControlChildSubtree',
  );

  bool _isRegistered = false;
  String? _registeredKey;

  bool _showPulseHighlight = false;
  bool _pulseEnabled = false;
  bool _showInvokeDot = false;
  int? _conflictChoiceIndex;
  FaMnemonicRegistry? _listenedRegistry;

  bool _hasDescendantTooltip = false;
  String? _cachedAutoTooltipLabel;
  bool _descendantInspectionScheduled = false;

  late final AnimationController _pulseController;
  late final Animation<double> _pulseOpacity;

  late final AnimationController _invokeDotController;
  late final Animation<double> _invokeDotOpacity;

  FaMnemonicRegistry get _effectiveRegistry =>
      widget.config.registry ?? FlutterArtist.mnemonicRegistry;

  void _attachRegistryListeners() {
    final FaMnemonicRegistry target = _effectiveRegistry;
    if (_listenedRegistry == target) return;
    _detachRegistryListeners();
    _listenedRegistry = target;
    target.peekPulseTrigger.addListener(_onPeekPulseTriggered);
    target.conflictBadgesNotifier.addListener(_onConflictBadgesChanged);
    target.invokedPulseNotifier.addListener(_onInvokedPulseChanged);
  }

  void _detachRegistryListeners() {
    _listenedRegistry?.peekPulseTrigger.removeListener(_onPeekPulseTriggered);
    _listenedRegistry?.conflictBadgesNotifier
        .removeListener(_onConflictBadgesChanged);
    _listenedRegistry?.invokedPulseNotifier
        .removeListener(_onInvokedPulseChanged);
    _listenedRegistry = null;
  }

  void _onInvokedPulseChanged() {
    if (!mounted) return;
    final payload = _listenedRegistry?.invokedPulseNotifier.value;
    if (payload == null || !identical(payload.owner, this)) {
      return;
    }

    // Shortcut execution shows only a subtle 1-second dot at top-right,
    // without full border/badge peek highlight.
    _pulseController.stop();
    setState(() {
      _showPulseHighlight = false;
      _pulseEnabled = false;
      _showInvokeDot = true;
    });
    _invokeDotController.forward(from: 0.0);
  }

  void _onConflictBadgesChanged() {
    if (!mounted) return;
    final int? assignedIndex =
    _listenedRegistry?.conflictBadgesNotifier.value[this];
    if (_conflictChoiceIndex == assignedIndex) return;

    if (assignedIndex != null && _showPulseHighlight) {
      _pulseController.stop();
    }

    setState(() {
      _conflictChoiceIndex = assignedIndex;
      if (assignedIndex != null) {
        _showPulseHighlight = false;
        _pulseEnabled = true;
      }
    });
  }

  void _onPeekPulseTriggered() {
    if (!mounted) return;

    // Safe to call visitChildElements here because KeyEvent runs outside build().
    final bool canShow = _isCurrentlyTopAndCurrentRoute();
    if (!canShow) {
      if (_showPulseHighlight) {
        _pulseController.stop();
        setState(() {
          _showPulseHighlight = false;
          _pulseEnabled = false;
        });
      }
      return;
    }

    final bool enabled = _resolveChildInvoker() != null;
    setState(() {
      _showPulseHighlight = true;
      _pulseEnabled = enabled;
    });
    _pulseController.forward(from: 0.0);
  }

  /// Schedules a post-frame inspection of the child subtree (inside
  /// [_childSubtreeKey], excluding [MnemonicControl]'s own outer [Tooltip])
  /// to detect existing [Tooltip] widgets and cache the inferred label for
  /// [MnemonicControlConfig.autoTooltip].
  void _scheduleDescendantTooltipInspection() {
    final bool wantsTooltip =
        (widget.tooltip != null && widget.tooltip!.trim().isNotEmpty) ||
            widget.config.autoTooltip;
    if (!wantsTooltip || _descendantInspectionScheduled) {
      return;
    }

    _descendantInspectionScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _descendantInspectionScheduled = false;
      if (!mounted) return;

      final BuildContext? subtreeContext = _childSubtreeKey.currentContext;
      if (subtreeContext == null) return;

      bool foundTooltip = false;
      void checkTooltip(Element element) {
        if (foundTooltip) return;
        if (element.widget is Tooltip) {
          foundTooltip = true;
          return;
        }
        element.visitChildren(checkTooltip);
      }

      subtreeContext.visitChildElements(checkTooltip);

      String? inferredLabel;
      if (!foundTooltip &&
          widget.config.autoTooltip &&
          (widget.tooltip == null || widget.tooltip!.trim().isEmpty)) {
        final String resolved = _inferActionLabel();
        if (resolved != getWidgetOwnerClassName()) {
          inferredLabel = resolved;
        }
      }

      if (foundTooltip) {
        assert(() {
          DebugPrinter.printDebug(
            DebugCat.viewFocus,
            'MnemonicControl(${widget
                .mnemonicKey}) detected an existing descendant '
                'Tooltip widget. Suppressing outer MnemonicControl tooltip to avoid '
                'overlapping tooltips. Move the tooltip text to `MnemonicControl(tooltip: ...)` '
                'if you want the shortcut suffix appended automatically.',
          );
          return true;
        }());
      }

      if (_hasDescendantTooltip != foundTooltip ||
          _cachedAutoTooltipLabel != inferredLabel) {
        setState(() {
          _hasDescendantTooltip = foundTooltip;
          _cachedAutoTooltipLabel = inferredLabel;
        });
      }
    });
  }

  String? _resolveEffectiveTooltipMessage(String normalizedKey) {
    if (normalizedKey.isEmpty || _hasDescendantTooltip) {
      return null;
    }

    final MnemonicControlShortcut shortcut = MnemonicControlShortcut(
      mnemonicKey: normalizedKey,
    );

    final String? explicitTooltip = widget.tooltip?.trim();
    if (explicitTooltip != null && explicitTooltip.isNotEmpty) {
      return shortcut.formatTooltip(explicitTooltip);
    }

    if (widget.config.autoTooltip) {
      final String? baseLabel =
      (widget.config.actionLabel
          ?.trim()
          .isNotEmpty ?? false)
          ? widget.config.actionLabel!.trim()
          : _cachedAutoTooltipLabel;
      if (baseLabel != null && baseLabel.isNotEmpty) {
        return shortcut.formatTooltip(baseLabel);
      }
      return shortcut.shortcutLabel;
    }

    return null;
  }

  @override
  ContextProviderViewType get type => ContextProviderViewType.shelfFragment;

  @override
  FeatureModule? _getRelatedModule() {
    return null;
  }

  @override
  String getWidgetOwnerClassName() {
    return "MnemonicControl";
  }

  @override
  FocusRegionType getRegionType() {
    return FocusRegionType.storageSectionView;
  }

  @override
  String getUnitName() {
    return "mnemonic:${MnemonicControlShortcut.normalizeKey(
        widget.mnemonicKey)}";
  }

  @override
  FeatureModel? get featureModel => null;

  @override
  BlockViewContext? get blockViewContext => null;

  @override
  ScalarViewContext? get scalarContextType => null;

  @override
  ProzessViewContext? get prozessViewContext => null;

  @override
  StageViewContext? get stageViewContext => null;

  @override
  TaskViewContext? get taskViewContext => null;

  @override
  LovViewContext? get lovViewContext => null;

  @override
  String getDebugLabel() {
    return "MnemonicControl(${MnemonicControlShortcut.normalizeKey(
        widget.mnemonicKey)})";
  }

  @override
  bool hasError() {
    return false;
  }

  @override
  List<_QuickSuggestionButton> createQuickSuggestionButtons(
      BuildContext context,) {
    return const <_QuickSuggestionButton>[];
  }

  @override
  void addWidgetState({required bool isVisible}) {
    FlutterArtist.storage.ui._addMnemonicControlViewState(
      widgetState: this,
      isVisible: isVisible,
    );
    _syncRegistry();
  }

  @override
  void removeWidgetState() {
    FlutterArtist.storage.ui._removeMnemonicControlViewState(
      widgetState: this,
    );
    _unregisterCurrent();
  }

  @override
  void checkAndFreeMemory() {
    // No dedicated module allocation owned directly by MnemonicControl.
  }

  @override
  void executeAfterBuild() {
    // Intentionally empty placeholder hook.
  }

  @override
  void setBuildingState({required bool isBuilding}) {
    // No building flag state needed.
  }

  bool _isCurrentlyTopAndCurrentRoute() {
    if (!mounted || !isOnTop) return false;

    // 1. Route isolation: blocks controls obscured by a Dialog or pushed route.
    final ModalRoute<dynamic>? route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) {
      return false;
    }

    // 2. Drawer / EndDrawer isolation: when a Drawer or EndDrawer is open,
    // only MnemonicControls inside that DrawerControllerState remain active;
    // controls on the underlying Scaffold body are muted.
    final bool isDrawerOpen = FlutterArtist.backstage.drawer.isOpen ||
        FlutterArtist.backstage.endDrawer.isOpen;
    if (isDrawerOpen &&
        context.findAncestorStateOfType<DrawerControllerState>() == null) {
      return false;
    }

    return true;
  }

  bool _hasDisallowedLargeContainer(BuildContext targetContext) {
    bool foundLargeContainer = false;
    void check(Element element) {
      if (foundLargeContainer) return;
      final Widget w = element.widget;
      if (w is Scrollable || w is Table || w is TabBar || w is TabBarView) {
        foundLargeContainer = true;
        return;
      }
      element.visitChildren(check);
    }

    targetContext.visitChildElements(check);
    return foundLargeContainer;
  }

  VoidCallback? _resolveChildInvoker() {
    if (!mounted) return null;
    if (_hasDisallowedLargeContainer(context)) {
      assert(() {
        DebugPrinter.printDebug(
          DebugCat.viewFocus,
          'MnemonicControl(${widget.mnemonicKey}) wraps a container '
              '(Scrollable/Table/TabBar/TabBarView). Wrap a single button or '
              'action widget instead.',
        );
        return true;
      }());
      return null;
    }

    VoidCallback? resolved;
    void visit(Element element) {
      if (resolved != null) return;
      final Widget w = element.widget;

      if (w is ButtonStyleButton) {
        if (w.onPressed != null) {
          resolved = w.onPressed;
        }
        return;
      }
      if (w is IconButton) {
        if (w.onPressed != null) {
          resolved = w.onPressed;
        }
        return;
      }
      if (w is InkWell) {
        if (w.onTap != null) {
          resolved = w.onTap;
        }
        return;
      }
      if (w is GestureDetector) {
        if (w.onTap != null) {
          resolved = w.onTap;
        }
        return;
      }

      element.visitChildren(visit);
    }

    context.visitChildElements(visit);
    return resolved;
  }

  String _inferActionLabel() {
    if (widget.config.actionLabel != null &&
        widget.config.actionLabel!.trim().isNotEmpty) {
      return widget.config.actionLabel!.trim();
    }
    if (!mounted) {
      return getWidgetOwnerClassName();
    }

    String? textLabel;
    String? tooltipLabel;

    void findLabel(Element element) {
      if (textLabel != null) return;
      final Widget w = element.widget;
      if (w is Text && (w.data ?? '')
          .trim()
          .isNotEmpty) {
        textLabel = w.data!.trim();
        return;
      }
      if (tooltipLabel == null &&
          w is Tooltip &&
          (w.message ?? '')
              .trim()
              .isNotEmpty) {
        tooltipLabel = w.message!.trim();
      }
      element.visitChildren(findLabel);
    }

    final BuildContext inspectionContext =
        _childSubtreeKey.currentContext ?? context;
    inspectionContext.visitChildElements(findLabel);
    return textLabel ?? tooltipLabel ?? getWidgetOwnerClassName();
  }

  void _syncRegistry() {
    final String normalized = MnemonicControlShortcut.normalizeKey(
      widget.mnemonicKey,
    );
    if (_registeredKey != null && _registeredKey != normalized) {
      _effectiveRegistry.unregister(mnemonicKey: _registeredKey!, owner: this);
      _isRegistered = false;
      _registeredKey = null;
    }

    if (!mounted || normalized.isEmpty) {
      _unregisterCurrent();
      return;
    }

    _effectiveRegistry.register(
      FaMnemonicEntry(
        mnemonicKey: normalized,
        // Resolve lazily when needed (e.g. conflict QuickDialog), never during build/mount.
        resolveLabel: _inferActionLabel,
        owner: this,
        isActive: _isCurrentlyTopAndCurrentRoute,
        resolveInvoker: _resolveChildInvoker,
      ),
    );
    _isRegistered = true;
    _registeredKey = normalized;
  }

  void _unregisterCurrent() {
    if (!_isRegistered && _registeredKey == null) return;
    final String? keyToRemove = _registeredKey ?? widget.mnemonicKey;
    if (keyToRemove != null && keyToRemove
        .trim()
        .isNotEmpty) {
      _effectiveRegistry.unregister(mnemonicKey: keyToRemove, owner: this);
    }
    _isRegistered = false;
    _registeredKey = null;
  }

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    );

    // Hold full visibility briefly (35%), then fade out smoothly (65%) over 1 second.
    _pulseOpacity = TweenSequence<double>([
      TweenSequenceItem(
        tween: ConstantTween<double>(1.0),
        weight: 35,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 0.0).chain(
          CurveTween(curve: Curves.easeOutCubic),
        ),
        weight: 65,
      ),
    ]).animate(_pulseController);

    _pulseController.addStatusListener((AnimationStatus status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() {
          _showPulseHighlight = false;
          _pulseEnabled = false;
        });
      }
    });

    _invokeDotController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    );

    _invokeDotOpacity = TweenSequence<double>([
      TweenSequenceItem(
        tween: ConstantTween<double>(1.0),
        weight: 35,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 0.0).chain(
          CurveTween(curve: Curves.easeOutCubic),
        ),
        weight: 65,
      ),
    ]).animate(_invokeDotController);

    _invokeDotController.addStatusListener((AnimationStatus status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() {
          _showInvokeDot = false;
        });
      }
    });

    _attachRegistryListeners();
    _scheduleDescendantTooltipInspection();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncRegistry();
  }

  @override
  void didPush() {
    super.didPush();
    _syncRegistry();
  }

  @override
  void didPop() {
    super.didPop();
    _unregisterCurrent();
  }

  @override
  void didPushNext() {
    super.didPushNext();
    _syncRegistry();
  }

  @override
  void didPopNext() {
    super.didPopNext();
    _syncRegistry();
  }

  @override
  void didUpdateWidget(covariant MnemonicControlBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mnemonicKey != widget.mnemonicKey ||
        oldWidget.config.registry != widget.config.registry) {
      final FaMnemonicRegistry oldReg =
          oldWidget.config.registry ?? FlutterArtist.mnemonicRegistry;
      oldReg.unregister(mnemonicKey: oldWidget.mnemonicKey, owner: this);
      _isRegistered = false;
      _registeredKey = null;
      _attachRegistryListeners();
      _syncRegistry();
    }

    if (oldWidget.tooltip != widget.tooltip ||
        oldWidget.config.autoTooltip != widget.config.autoTooltip ||
        oldWidget.config.actionLabel != widget.config.actionLabel) {
      _scheduleDescendantTooltipInspection();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _invokeDotController.dispose();
    _detachRegistryListeners();
    _unregisterCurrent();
    super.dispose();
  }

  @override
  Widget buildContent(BuildContext context) {
    final String normalizedKey = MnemonicControlShortcut.normalizeKey(
      widget.mnemonicKey,
    );

    Widget builtChild = KeyedSubtree(
      key: _childSubtreeKey,
      child: widget.build(),
    );
    if (widget.config.excludeFocus) {
      builtChild = ExcludeFocus(
        excluding: true,
        child: builtChild,
      );
    }

    final String? effectiveTooltip =
    _resolveEffectiveTooltipMessage(normalizedKey);
    if (effectiveTooltip != null) {
      builtChild = Tooltip(
        message: effectiveTooltip,
        child: builtChild,
      );
    }

    final ColorScheme colorScheme = Theme
        .of(context)
        .colorScheme;
    final bool isConflictTarget = _conflictChoiceIndex != null;
    final bool showPeekOverlay =
        normalizedKey.isNotEmpty && (_showPulseHighlight || isConflictTarget);

    if (!showPeekOverlay && !_showInvokeDot) {
      return builtChild;
    }

    final List<Widget> overlayChildren = <Widget>[builtChild];

    if (showPeekOverlay) {
      final bool isHighlighted = isConflictTarget || _pulseEnabled;
      final String badgeText =
      isConflictTarget ? '$_conflictChoiceIndex' : normalizedKey;

      final Color badgeBg = isHighlighted
          ? colorScheme.primary
          : colorScheme.surfaceContainerHighest;
      final Color badgeFg =
      isHighlighted ? colorScheme.onPrimary : colorScheme.onSurfaceVariant;
      final Color borderColor = isHighlighted
          ? colorScheme.primary.withValues(alpha: 0.85)
          : colorScheme.outlineVariant;
      final Color tintColor = isHighlighted
          ? colorScheme.primary.withValues(
          alpha: isConflictTarget ? 0.12 : 0.08)
          : Colors.transparent;

      final Widget highlightBorder = DecoratedBox(
        decoration: BoxDecoration(
          color: tintColor,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: borderColor, width: 1.25),
        ),
      );

      final Widget badgeWidget = Container(
        padding: EdgeInsets.symmetric(
          horizontal: isConflictTarget ? 5 : 4,
          vertical: 1,
        ),
        decoration: BoxDecoration(
          color: badgeBg,
          borderRadius: BorderRadius.circular(3.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 3,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Text(
          badgeText,
          style: TextStyle(
            color: badgeFg,
            fontSize: isConflictTarget ? 9.5 : 9,
            fontWeight: FontWeight.w600,
            height: 1.1,
          ),
        ),
      );

      overlayChildren.addAll([
        Positioned.fill(
          child: IgnorePointer(
            child: isConflictTarget
                ? highlightBorder
                : FadeTransition(
              opacity: _pulseOpacity,
              child: highlightBorder,
            ),
          ),
        ),
        Positioned(
          top: -6,
          right: -4,
          child: IgnorePointer(
            child: isConflictTarget
                ? badgeWidget
                : FadeTransition(
              opacity: _pulseOpacity,
              child: badgeWidget,
            ),
          ),
        ),
      ]);
    }

    if (_showInvokeDot) {
      overlayChildren.add(
        Positioned(
          top: -3,
          right: -3,
          child: IgnorePointer(
            child: FadeTransition(
              opacity: _invokeDotOpacity,
              child: Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: colorScheme.primary,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colorScheme.surface,
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.25),
                      blurRadius: 2.5,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: overlayChildren,
    );
  }
}