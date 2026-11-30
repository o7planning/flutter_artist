part of '../../core.dart';

class LovViewBuilder extends _ContextProviderView {
  final LovModel lovModel;
  final Widget Function() build;

  /// Optional confirmation callback invoked when pressing `Enter` inside this view.
  /// Automatically falls back to the enclosing [_LovDialogScope.onConfirm] if omitted.
  final VoidCallback? onConfirm;

  @override
  final LovViewConfig config;

  const LovViewBuilder({
    super.key,
    required super.ownerClassInstance,
    required super.description,
    required this.lovModel,
    this.onConfirm,
    LovViewConfig? config,
    required this.build,
  }) : config = config ?? const LovViewConfig();

  @override
  State<StatefulWidget> createState() => _LovViewBuilderState();
}

class _LovViewBuilderState extends _ContextProviderViewState<LovViewBuilder> {
  final ScrollController _scrollController = ScrollController();
  final Map<Comparable, GlobalKey> _itemKeys = {};

  Comparable? _lastScrolledHighlightedId;
  int _lastHighlightedIndex = -1;

  @override
  ContextProviderViewType get type => ContextProviderViewType.lovItemsView;

  @override
  Shelf? _getRelatedModule() => widget.lovModel.shelf;

  @override
  FocusRegionType getRegionType() => FocusRegionType.lovItemsView;

  @override
  String getUnitName() => widget.lovModel.name;

  @override
  String getWidgetOwnerClassName() => getClassName(widget.lovModel);

  @override
  BlockViewContext? get blockViewContext => null;

  @override
  ScalarViewContext? get scalarContextType => null;


  @override
  FeatureModel? get featureModel => null;

  @override
  LovViewContext? get lovViewContext => widget.config.lovViewContext;

  @override
  ProzessViewContext? get prozessViewContext => null;

  @override
  StageViewContext? get stageViewContext => null;

  @override
  TaskViewContext? get taskViewContext => null;

  @override
  void addWidgetState({required bool isVisible}) {
    widget.lovModel.ui._addLovContentViewWidgetState(
      widgetState: this,
      isVisible: isVisible,
    );
  }

  @override
  void removeWidgetState() {
    widget.lovModel.ui._removeLovContentViewWidgetState(
      widgetState: this,
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget buildContent(BuildContext context) {
    final Set<Comparable> activeIds = widget.lovModel.itemIds.toSet();
    _itemKeys.removeWhere((id, _) => !activeIds.contains(id));

    return _LovViewRenderScope(
      scrollController: _scrollController,
      keyForItem: (Identifiable<Comparable> item) =>
          _itemKeys.putIfAbsent(item.id, () => GlobalKey()),
      child: widget.build(),
    );
  }

  @override
  KeyEventResult onKeyEvent(FocusNode node, KeyEvent event) {
    final VoidCallback? effectiveOnConfirm =
        widget.onConfirm ?? _LovDialogScope
            .maybeOf(context)
            ?.onConfirm;

    return _ViewFocusUtils.handleLovItemsKeyEvent(
      lovModel: widget.lovModel,
      event: event,
      onConfirm: effectiveOnConfirm,
    );
  }

  @override
  String getDebugLabel() => "LovView(${widget.lovModel.name})";

  @override
  bool hasError() => widget.lovModel.hasError;

  @override
  List<_QuickSuggestionButton> createQuickSuggestionButtons(
      BuildContext context,) {
    return [
      QuickSuggestionBarUtils.createLovErrorButton(context, widget.lovModel),
      QuickSuggestionBarUtils.createLovRequeryButton(context, widget.lovModel),
    ];
  }

  @override
  void checkAndFreeMemory() {
    FlutterArtist.storage._checkToRemoveShelf(widget.lovModel.shelf);
  }

  @override
  void executeAfterBuild() {
    final Comparable? highlightedId = widget.lovModel.highlightedItemId;
    final int highlightedIndex = widget.lovModel.highlightedItemIndex;

    if (highlightedId == null || highlightedIndex < 0) {
      _lastScrolledHighlightedId = null;
      _lastHighlightedIndex = -1;
      return;
    }

    if (highlightedId != _lastScrolledHighlightedId) {
      final bool movingDown = _lastHighlightedIndex < 0 ||
          highlightedIndex >= _lastHighlightedIndex;
      _lastScrolledHighlightedId = highlightedId;
      _lastHighlightedIndex = highlightedIndex;

      _scrollToHighlightedItem(
        highlightedId: highlightedId,
        highlightedIndex: highlightedIndex,
        movingDown: movingDown,
      );
    }
  }

  void _scrollToHighlightedItem({
    required Comparable highlightedId,
    required int highlightedIndex,
    required bool movingDown,
  }) {
    final ScrollPositionAlignmentPolicy policy = movingDown
        ? ScrollPositionAlignmentPolicy.keepVisibleAtEnd
        : ScrollPositionAlignmentPolicy.keepVisibleAtStart;

    // 1. Direct reveal when the target item widget is already built in viewport/cache.
    final BuildContext? targetContext =
        _itemKeys[highlightedId]?.currentContext;
    if (targetContext != null && targetContext.mounted) {
      Scrollable.ensureVisible(
        targetContext,
        alignmentPolicy: policy,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
      );
      return;
    }

    // 2. Virtualized list fallback (e.g., ListView.builder / GridView.builder when
    //    jumping far via Home / End / PageDown): estimate offset first so the builder
    //    materializes the target item, then snap cleanly on the next frame.
    final int count = widget.lovModel.itemCount;
    if (_scrollController.hasClients && count > 1) {
      final double fraction = (highlightedIndex / (count - 1)).clamp(0.0, 1.0);
      final double roughOffset =
          fraction * _scrollController.position.maxScrollExtent;
      _scrollController.jumpTo(roughOffset);

      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final BuildContext? materializedContext =
            _itemKeys[highlightedId]?.currentContext;
        if (materializedContext != null && materializedContext.mounted) {
          Scrollable.ensureVisible(
            materializedContext,
            alignmentPolicy: policy,
            duration: const Duration(milliseconds: 110),
            curve: Curves.easeOutCubic,
          );
        }
      });
    }
  }

  @override
  void setBuildingState({required bool isBuilding}) {}
}
