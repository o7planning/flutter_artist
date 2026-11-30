part of '../../core.dart';

class StageViewBuilder extends _ContextProviderView {
  final Stage stage;
  final QuickSuggestionMode quickSuggestionMode;
  final Widget Function() build;
  final StageViewContext stageViewContext;

  const StageViewBuilder({
    super.key,
    required super.ownerClassInstance,
    required super.description,
    required this.stage,
    this.quickSuggestionMode = QuickSuggestionMode.showIfError,
    this.stageViewContext = StageViewContext.initData,
    required this.build,
  });

  @override
  State<StatefulWidget> createState() {
    return _StageViewBuilderState();
  }

  @override
  ViewConfig get config => _InternalViewConfig();
}

class _StageViewBuilderState
    extends _ContextProviderViewState<StageViewBuilder> {
  @override
  ContextProviderViewType get type => ContextProviderViewType.stageView;

  @override
  Shelf? _getRelatedModule() {
    return null;
  }

  @override
  String getWidgetOwnerClassName() {
    return getClassName(widget.stage);
  }

  @override
  FocusRegionType getRegionType() {
    return FocusRegionType.stageView;
  }

  @override
  String getUnitName() {
    return widget.stage.name;
  }

  @override
  Stage? get featureModel => widget.stage;

  @override
  BlockViewContext? get blockViewContext => null;

  @override
  ScalarViewContext? get scalarContextType => null;

  @override
  ProzessViewContext? get prozessViewContext => null;

  @override
  StageViewContext? get stageViewContext => widget.stageViewContext;

  @override
  TaskViewContext? get taskViewContext => null;

  @override
  LovViewContext? get lovViewContext => null;

  @override
  void addWidgetState({required bool isVisible}) {
    widget.stage.ui._addStageBaseViewWidgetState(
      widgetState: this,
      isVisible: isVisible,
    );
  }

  @override
  void removeWidgetState() {
    widget.stage.ui._removeStageBaseViewWidgetState(
      widgetState: this,
    );
  }

  @override
  Widget buildContent(BuildContext context) {
    final isValid = _StagesViewSwitcherScope.maybeOf(context) != null;
    if (!isValid) {
      return ErrorMessageView(
        message: 'StageView and StageViewBuilder must be child widget '
            'of ProzessStageViewSwitcherBuilder or ProzessStageViewSwitcher!',
      );
    }
    return widget.build();
  }

  @override
  String getDebugLabel() {
    return "StageView(${widget.stage.name})";
  }

  @override
  bool hasError() {
    return widget.stage.hasError;
  }

  @override
  List<_QuickSuggestionButton> createQuickSuggestionButtons(
    BuildContext context,
  ) {
    return [
      QuickSuggestionBarUtils.createStageErrorButton(
        context,
        widget.stage,
      ),
    ];
  }

  @override
  void checkAndFreeMemory() {
    FlutterArtist.storage.desk._checkToRemoveActivity(widget.stage.activity);
  }

  @override
  void executeAfterBuild() {
    // Do nothing.
  }

  @override
  void setBuildingState({required bool isBuilding}) {
    //
  }
}
