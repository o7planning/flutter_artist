part of '../core.dart';

abstract interface class IContextProviderViewState {
  ShowMode showMode = ShowMode.production;

  ContextProviderViewType get type;

  String get locationInfo;

  String get description;

  void setState(Function() func) {}
}

// Google Search: Flutter NavigatorObserver Aware.
abstract class _ContextProviderViewState<W extends _ContextProviderView>
    extends State<W> //
// Google Search: Flutter NavigatorObserver Aware.
    with
        RouteAware
    implements
        IContextProviderViewState {
  String? __modelRouteName;

  FaRouteData? __faRoute;

  FaRouteData? get faRoute => __faRoute;

  double __maxSize = 0;

  double get maxSize => __maxSize;

  int _refreshCount = 0;

  // Tracks whether this view is currently on top of its route/stack without
  // another route or dialog pushed on top of it.
  bool _isOnTop = true;

  bool get isOnTop => _isOnTop;

  void _setOnTop(bool value) {
    if (_isOnTop == value) return;
    _isOnTop = value;
  }

  void __setRouteName(ModalRoute? modalRoute) {
    if (modalRoute == null) {
      __faRoute = null;
    } else {
      if (modalRoute.settings.arguments is FaRouteData) {
        final data = modalRoute.settings.arguments as FaRouteData;
        __faRoute = data;
        _getRelatedModule()?._addVisitedRouteKey(data.route.path);
        // IMPORTANT:
        if (provideBlockItemsContext || provideScalarValueContext) {
          FlutterArtist._removeCommonRouteKey(data.key);
        }
      } else {
        __faRoute = null;
      }
    }
  }

  FeatureModel? get featureModel;

  @override
  ShowMode showMode = ShowMode.production;

  LovViewContext? get lovViewContext;

  BlockViewContext? get blockViewContext;

  ScalarViewContext? get scalarContextType;

  ProzessViewContext? get prozessViewContext;

  StageViewContext? get stageViewContext;

  TaskViewContext? get taskViewContext;

  bool get provideLovItemsContext =>
      lovViewContext?.provideItemsContext ?? false;

  bool get provideBlockItemsContext =>
      blockViewContext?.provideItemsContext ?? false;

  bool get provideBlockItemDetailContext =>
      blockViewContext?.provideItemDetailContext ?? false;

  bool get provideBlockFormContext =>
      blockViewContext?.provideFormContext ?? false;

  bool get provideStageFormContext =>
      stageViewContext?.provideFormContext ?? false;

  bool get provideTaskFormContext =>
      taskViewContext?.provideFormContext ?? false;

  bool get provideScalarValueContext =>
      scalarContextType?.provideValueContext ?? false;

  bool get provideStageInitDataContext =>
      stageViewContext?.provideInitDataContext ?? false;

  bool get provideTaskInitDataContext =>
      taskViewContext?.provideInitDataContext ?? false;

  bool get provideProzessInitDataContext =>
      prozessViewContext?.provideInitDataContext ?? false;

  bool get provideActivityV1Context => false;

  bool isContextKind(ContextKind? contextKind) {
    switch (contextKind) {
      case null:
      // Do not change!
        return true;
      case ContextKind.scalarValue:
        return provideScalarValueContext;
      case ContextKind.blockItems:
        return provideBlockItemsContext;
      case ContextKind.blockItemDetail:
        return provideBlockItemDetailContext;
      case ContextKind.blockForm:
        return provideBlockFormContext;
      case ContextKind.stageForm:
        return provideStageFormContext;
      case ContextKind.taskForm:
        return provideTaskFormContext;
      case ContextKind.activity:
        return provideActivityV1Context;
      case ContextKind.taskInitData:
        return provideTaskInitDataContext;
      case ContextKind.stageInitData:
        return provideStageInitDataContext;
      case ContextKind.prozessInitData:
        return provideProzessInitDataContext;
      case ContextKind.lovItems:
        return provideLovItemsContext;
    }
  }

  @override
  ContextProviderViewType get type;

  @override
  String get locationInfo => getClassName(widget.ownerClassInstance);

  void setBuildingState({required bool isBuilding});

  void executeAfterBuild();

  void addWidgetState({required bool isVisible});

  void removeWidgetState();

  Widget buildContent(BuildContext context);

  /// Returns the logical name of the unit owning this view
  /// (e.g., [Block.name], [FilterModel.name], [Task.name]).
  String getUnitName();

  /// Returns the semantic [FocusRegionType] identifying this view region.
  FocusRegionType getRegionType();

  Widget __buildContentInternal(BuildContext context) {
    Widget content;
    if (widget.config.quickSuggestionMode == QuickSuggestionMode.showIfError) {
      content = Stack(
        children: [
          buildContent(context),
          if (hasError())
            Positioned(
              top: 5,
              right: 5,
              child: _buildQuickSuggestionButtonsBar(context),
            ),
        ],
      );
    } else {
      content = buildContent(context);
    }

    final ActiveFocusRegion regionInfo = ActiveFocusRegion(
      moduleName: _getRelatedModule()?.name,
      unitName: getUnitName(),
      regionType: getRegionType(),
    );

    return _FocusableViewRegion(
      debugLabel: getDebugLabel(),
      enabled: widget.config.enableRegionFocus,
      allowDescendantFocus: widget.config.allowDescendantFocus,
      mouseFocusPolicy: widget.config.mouseFocusPolicy,
      onKeyEvent: widget.config.enableKeyboardNavigation ? onKeyEvent : null,
      regionInfo: regionInfo,
      featureModel: featureModel,
      child: content,
    );
  }

  Widget _buildQuickSuggestionButtonsBar(BuildContext context) {
    return _QuickSuggestionButtonsBar(
      children: createQuickSuggestionButtons(context),
    );
  }

  List<_QuickSuggestionButton> createQuickSuggestionButtons(
      BuildContext context,);

  String getDebugLabel();

  bool hasError();

  ///
  /// Class name of Owner (Block, FormModel, FilterModel).
  ///
  String getWidgetOwnerClassName();

  void checkAndFreeMemory();

  KeyEventResult onKeyEvent(FocusNode node, KeyEvent event) {
    return KeyEventResult.ignored;
  }

  @override
  String get description {
    return widget.description == null || widget.description!.trim().isEmpty
        ? "${getWidgetOwnerClassName()} (${type.name})"
        : widget.description!;
  }

  void refreshState({bool force = false}) {
    if (force) {
      setState(() {});
    } else {
      if (_refreshCount < FlutterArtist.executor.executionUnitCount) {
        _refreshCount = FlutterArtist.executor.executionUnitCount;
        setState(() {});
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    SchedulerBinding.instance.addPostFrameCallback((_) {
      __executeAfterBuild();
    });
    setBuildingState(isBuilding: true);
    //
    return showMode == ShowMode.production
        ? __buildContentInternal(context)
        : _DevContainer(
      child: __buildContentInternal(context),
    );
  }

  FeatureModule? _getRelatedModule();

  void __addWidgetState({required bool isVisible}) {
    addWidgetState(isVisible: isVisible);
    if (isVisible) {
      final FeatureModule? module = _getRelatedModule();
      if (module != null) {
        module._markAsOrphaned(false);
      }
    }
  }

  void __removeWidgetState() {
    removeWidgetState();
  }

  Future<void> __executeAfterBuild() async {
    setBuildingState(isBuilding: false);
    // IMPORTANT: Do not remove below line:
    await Future.delayed(Duration.zero);
    setBuildingState(isBuilding: false);
    //
    executeAfterBuild();
  }

  @override
  void initState() {
    super.initState();
    _isOnTop = true;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    //
    final ModalRoute modalRoute = ModalRoute.of(context)!;
    //
    FlutterArtist.navigatorObserver.subscribe(this, modalRoute);
    //
    __modelRouteName = modalRoute.settings.name;
    final bool topRouteIsDialog =
        FlutterArtist.navigatorObserver.topRouteIsPopupRoute;

    final String? topRouteName =
        FlutterArtist.navigatorObserver.topRoute?.settings.name;

    final ModalRoute? currentTopRoute =
        FlutterArtist.navigatorObserver.topRoute;
    _setOnTop(currentTopRoute == null || currentTopRoute == modalRoute);

    // Test: Event/62a  && Action/30a (Dialog)
    if (topRouteIsDialog) {
      // Do nothing!
    } else {
      if (__modelRouteName == topRouteName) {
        __addWidgetState(isVisible: true);
        //
        DebugPrinter.printDebug(
          DebugCat.routeAware,
          ' ---->  [RouteAware] ---------> didChangeDependencies (+): $__modelRouteName'
              ' ---->  ${getClassNameWithoutGenerics(widget)}',
        );
      } else {
        if (modalRoute is! DialogRoute) {
          __addWidgetState(isVisible: false);
          //
          DebugPrinter.printDebug(
            DebugCat.routeAware,
            ' ---->  [RouteAware] ---------> didChangeDependencies (-): $__modelRouteName'
                ' ---->  ${getClassNameWithoutGenerics(widget)}',
          );
        }
      }
    }
  }

  @override
  void dispose() {
    DebugPrinter.printDebug(
      DebugCat.routeAware,
      ' ---->  [RouteAware] ---------> unsubscribe: $__modelRouteName'
          ' ---->  ${getClassNameWithoutGenerics(widget)}',
    );
    //
    FlutterArtist.navigatorObserver.unsubscribe(this);
    //
    __removeWidgetState();
    //
    // Important (This code must be below of __removeWidgetState).
    super.dispose();
    //
    checkAndFreeMemory();
  }

  // This route has been pushed onto the navigator.
  // You can infer this is the current route when this method is called.
  @override
  void didPush() {
    _setOnTop(true);
    __addWidgetState(isVisible: true);
    //
    final ModalRoute? modalRoute = ModalRoute.of(context);
    __setRouteName(modalRoute);

    if (widget.config.enableRegionFocus) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          RegionTraversalUtils.ensureInitialFocusOnCurrentRoute();
        }
      });
    }

    DebugPrinter.printDebug(
      DebugCat.routeAware,
      ' ---->  [RouteAware] ---------> didPush: ${modalRoute?.settings.name}'
          ' ---->  ${getClassNameWithoutGenerics(widget)}',
    );
  }

  // This route has been popped off the navigator.
  @override
  void didPop() {
    _setOnTop(false);
    __addWidgetState(isVisible: false);
    //
    final ModalRoute? modalRoute = ModalRoute.of(context);
    //
    DebugPrinter.printDebug(
      DebugCat.routeAware,
      ' ---->  [RouteAware] ---------> didPop: ${modalRoute?.settings.name}'
          ' ---->  ${getClassNameWithoutGenerics(widget)}',
    );
  }

  // A new route has been pushed on top of this one.
  @override
  void didPushNext() {
    _setOnTop(false);
    // __addWidgetState(isVisible: false);
    //
    DebugPrinter.printDebug(
      DebugCat.routeAware,
      ' ---->  [RouteAware] ---------> didPushNext: ${ModalRoute
          .of(context)
          ?.settings
          .name}'
          ' ---->  ${getClassNameWithoutGenerics(widget)}',
    );
  }

  // Another route was popped off, and this route is now the current one.
  @override
  void didPopNext() {
    _setOnTop(true);
    // __addWidgetState(isVisible: true);
    //
    DebugPrinter.printDebug(
      DebugCat.routeAware,
      ' ---->  [RouteAware] ---------> didPopNext: ${ModalRoute
          .of(context)
          ?.settings
          .name}'
          ' ---->  ${getClassNameWithoutGenerics(widget)}',
    );
  }
}
