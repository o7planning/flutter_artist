part of '../../core.dart';

class _SortPanelBuilder extends _ContextProviderView {
  final SortModel sortModel;

  @override
  final SortPanelConfig config;
  final Widget Function() build;

  const _SortPanelBuilder({
    super.key,
    required super.ownerClassInstance,
    required super.description,
    required this.sortModel,
    required this.build,
    required SortPanelConfig? config,
  }) : config = config ?? const SortPanelConfig();

  @override
  State<StatefulWidget> createState() {
    return _SortPanelBuilderState();
  }
}

class _SortPanelBuilderState
    extends _ContextProviderViewState<_SortPanelBuilder> {
  @override
  ContextProviderViewType get type => ContextProviderViewType.sort;

  @override
  Shelf? _getRelatedModule() {
    return widget.sortModel.shelf;
  }

  @override
  String getWidgetOwnerClassName() {
    return getClassName(widget.sortModel);
  }

  @override
  FocusRegionType getRegionType() {
    return FocusRegionType.sortPanel;
  }

  @override
  String getUnitName() {
    return widget.sortModel.name;
  }

  // TODO: For Block SortPanel.
  @override
  FeatureModel? get featureModel => null;

  @override
  BlockViewContext? get blockViewContext => widget.config.blockViewContext;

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
  void setBuildingState({required bool isBuilding}) {
    widget.sortModel.ui._setSortPanelBuildingState(
      widgetState: this,
      isBuilding: isBuilding,
    );
  }

  @override
  void addWidgetState({required bool isVisible}) {
    widget.sortModel.ui._addSortPanelWidgetState(
      widgetState: this,
      isVisible: true,
    );
  }

  @override
  void removeWidgetState() {
    widget.sortModel.ui._removeSortPanelWidgetState(
      widgetState: this,
    );
  }

  @override
  void executeAfterBuild() {
    // widget.sortModel._afterBuildFilterPanel();
  }

  @override
  @_SortModelChangedAnnotation()
  Widget buildContent(BuildContext context) {
    widget.sortModel.ui._setSortPanelBuildingState(
      widgetState: this,
      isBuilding: true,
    );
    //
    return widget.build();
  }

  @override
  String getDebugLabel() {
    return "SortPanel(${widget.sortModel.name})";
  }

  @override
  bool hasError() {
    return widget.sortModel.hasError;
  }

  @override
  List<_QuickSuggestionButton> createQuickSuggestionButtons(
      BuildContext context) {
    return [];
  }

  @override
  void checkAndFreeMemory() {
    FlutterArtist.storage._checkToRemoveShelf(widget.sortModel.shelf);
  }
}
