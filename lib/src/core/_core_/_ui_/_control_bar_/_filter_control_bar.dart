part of '../../core.dart';

class FilterControlBar extends BaseControlBar<
    FilterModel, //
    FilterControlBarItemType,
    FilterControlBarItem> {
  final FilterModel filterModel;
  @override
  final FilterControlBarConfig config;

  const FilterControlBar({
    super.key,
    required super.ownerClassInstance,
    required super.description,
    required this.filterModel,
    required this.config,
    super.style,
    //
    super.leftItems = const [
      FilterControlBarItem.standard(FilterControlBarItemType.back),
    ],
    super.rightItems = const [
      FilterControlBarItem.standard(FilterControlBarItemType.divider),
      FilterControlBarItem.standard(FilterControlBarItemType.debugFilterModel),
    ],
  });

  @override
  State<StatefulWidget> createState() => _FilterControlBarState();
}

class _FilterControlBarState extends _BaseControlBarState<
    FilterModel, //
    FilterControlBarItemType,
    FilterControlBarItem,
    FilterControlBar> {
  @override
  ContextProviderViewType get type => ContextProviderViewType.controlBar;

  @override
  Shelf? _getRelatedModule() {
    return widget.filterModel.shelf;
  }

  @override
  FocusRegionType getRegionType() {
    return FocusRegionType.controlBar;
  }

  @override
  String getUnitName() {
    return widget.filterModel.name;
  }

  @override
  FilterModel? get featureModel => widget.filterModel;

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
  Widget? buildStandardButton(FilterControlBarItem item) {
    final type = item.type ?? FilterControlBarItemType.custom;
    switch (type) {
      case FilterControlBarItemType.divider:
        return ControlBarHelper.buildDivider();

      case FilterControlBarItemType.back:
        if (!widget.config.allowBackButton) return null;
        return ControlBarHelper.buildControlBarButton(
          context,
          style: widget.style,
          tooltip: type.formatTooltip("Back"),
          iconData: FaIconConstants.formBackIconData,
          onPressed: Navigator.of(context).canPop()
              ? () => Navigator.of(context).maybePop()
              : null,
        );
      case FilterControlBarItemType.debugFilterModel:
        if (!widget.config.allowDebugFilterModelInspectorButton) return null;
        final actionable =
            widget.filterModel.checkBeforeShowFilterModelInspector();
        return ControlBarHelper.buildControlBarButton(
          context,
          style: widget.style,
          tooltip: type.formatTooltip("Debug Filter Model Inspector"),
          iconData: FaIconConstants.filterModelDebugIconData,
          onAction: false,
          onPressed: actionable.yes
              ? () async {
                  await widget.filterModel.showDebugFilterModelInspector();
                }
              : null,
        );
      default:
        return null;
    }
  }

  @override
  String getDebugLabel() {
    return "FilterControlBar(${widget.filterModel.name})";
  }

  @override
  bool hasError() {
    return widget.filterModel.hasError;
  }

  @override
  String getWidgetOwnerClassName() =>
      getClassNameWithoutGenerics(widget.filterModel);

  @override
  void addWidgetState({required bool isVisible}) => widget.filterModel.ui
      ._addControlBarWidgetState(widgetState: this, isVisible: isVisible);

  @override
  void removeWidgetState() =>
      widget.filterModel.ui._removeControlBarWidgetState(widgetState: this);

  @override
  void checkAndFreeMemory() =>
      FlutterArtist.storage._checkToRemoveShelf(widget.filterModel.shelf);

  @override
  void executeAfterBuild() {}

  @override
  void setBuildingState({required bool isBuilding}) {}
}
