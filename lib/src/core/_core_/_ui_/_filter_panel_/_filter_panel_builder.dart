part of '../../core.dart';

class _FilterPanelBuilder extends _ContextProviderView {
  final FilterModel filterModel;
  final Widget Function() build;

  @override
  final FilterPanelConfig config;

  const _FilterPanelBuilder({
    required super.ownerClassInstance,
    required super.description,
    required this.filterModel,
    required this.build,
    required FilterPanelConfig? config,
    super.key,
  }) : config = config ?? const FilterPanelConfig();

  @override
  State<StatefulWidget> createState() {
    return _FilterPanelBuilderState();
  }
}

class _FilterPanelBuilderState
    extends _ContextProviderViewState<_FilterPanelBuilder> {
  GlobalKey<FormBuilderState> formKey = GlobalKey<FormBuilderState>();

  @override
  ContextProviderViewType get type => ContextProviderViewType.filter;

  @override
  Shelf? _getRelatedModule() {
    return widget.filterModel.shelf;
  }

  @override
  FocusRegionType getRegionType() {
    return FocusRegionType.filterPanel;
  }

  @override
  String getUnitName() {
    return widget.filterModel.name;
  }

  @override
  String getWidgetOwnerClassName() {
    return getClassName(widget.filterModel);
  }

  @override
  FilterModel? get featureModel => widget.filterModel;

  @override
  BlockViewContext? get blockViewContext => widget.config.blockViewContext;

  @override
  ScalarViewContext? get scalarContextType => widget.config.scalarViewContext;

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
    widget.filterModel.ui._setFilterPanelBuildingState(
      widgetState: this,
      isBuilding: isBuilding,
    );
  }

  @override
  void addWidgetState({required bool isVisible}) {
    widget.filterModel.ui._addFilterPanelWidgetState(
      widgetState: this,
      isVisible: true,
    );
  }

  @override
  void removeWidgetState() {
    widget.filterModel.ui._removeFilterPanelWidgetState(
      widgetState: this,
    );
  }

  @override
  void executeAfterBuild() {
    widget.filterModel._afterBuildFilterPanel();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // widget.filterModel._formKey = formKey;
  }

  @_FilterPanelChangeAnnotation()
  Future<void> _onChanged() async {
    if (FlutterArtist.executor.executingXModuleId != null) {
      return;
    }
    //
    bool isBuilding = widget.filterModel.ui._isWidgetStateBuilding(
      widgetState: this,
    );
    if (!isBuilding) {
      await widget.filterModel._onChangeFromFilterPanel(
        formKeyInstantValuesInUI: formKey.currentState?.instantValue ?? {},
      );
    }
  }

  @override
  @_FilterPanelChangeAnnotation()
  Widget buildContent(BuildContext context) {
    widget.filterModel.ui._setFilterPanelBuildingState(
      widgetState: this,
      isBuilding: true,
    );
    //
    return _buildFormBuilder(context);
  }

  @override
  String getDebugLabel() {
    return "FilterPanel(${widget.filterModel.name})";
  }

  @override
  bool hasError() {
    return widget.filterModel.hasError;
  }

  @override
  List<_QuickSuggestionButton> createQuickSuggestionButtons(
      BuildContext context) {
    return [
      QuickSuggestionBarUtils.createFilterModelErrorButton(
          context, widget.filterModel),
      QuickSuggestionBarUtils.createFilterModelRequeryButton(
          context, widget.filterModel),
    ];
  }

  Widget _buildFormBuilder(BuildContext context) {
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: (node, event) {
        // 1. Handle Filter Mnemonic Shortcuts
        final mnemonicResult = _FilterMnemonicHandler.handleKeyEvent(
          context: context,
          filterModel: widget.filterModel,
          screenNavigationContext: widget.config.screenNavigationContext,
          event: event,
        );
        if (mnemonicResult == KeyEventResult.handled) {
          return KeyEventResult.handled;
        }

        // 2. Handle custom Tab / Enter field focus navigation (resolveNextFocus)
        final navResult = _FocusNavDispatcher.handleFilterKeyEvent(
          node: node,
          event: event,
          filterModel: widget.filterModel,
          formState: formKey.currentState,
        );
        if (navResult == KeyEventResult.handled) {
          return KeyEventResult.handled;
        }

        // 3. Prevent Enter on single-line filter inputs from unfocusing the FilterPanel
        final enterGuardResult =
            FormFocusTraversalUtils.preventSingleLineEnterUnfocus(event);
        if (enterGuardResult == KeyEventResult.handled) {
          return KeyEventResult.handled;
        }

        // 4. Fallback: Circular focus traversal within this FilterPanel when resolveNextFocus() returns null
        return FormFocusTraversalUtils.handleFormTabTraversal(
          context: context,
          node: node,
          event: event,
          isCircular: widget.config.circularFocusTraversal,
        );
      },
      child: FormBuilder(
        key: formKey,
        initialValue: widget.filterModel._initialValuesForFilterPanel(),
        onChanged: _onChanged,
        child: AbsorbPointer(
          absorbing: !widget.filterModel.isEnabled(),
          child: widget.build(),
        ),
      ),
    );
  }

  @override
  void checkAndFreeMemory() {
    FlutterArtist.storage._checkToRemoveShelf(widget.filterModel.shelf);
  }
}
