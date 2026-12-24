part of '../../core.dart';

class BlockControlBar extends BaseControlBar<
    Block, //
    BlockControlBarItemType,
    BlockControlBarItem> {
  final Block block;
  @override
  final BlockControlBarConfig config;

  const BlockControlBar({
    super.key,
    required super.ownerClassInstance,
    required super.description,
    required this.block,
    required this.config,
    super.style,
    //
    super.leftItems = const [
      BlockControlBarItem.standard(BlockControlBarItemType.back),
      BlockControlBarItem.standard(BlockControlBarItemType.divider),
      BlockControlBarItem.standard(BlockControlBarItemType.create),
      BlockControlBarItem.standard(BlockControlBarItemType.duplicate),
      BlockControlBarItem.standard(BlockControlBarItemType.edit),
      BlockControlBarItem.standard(BlockControlBarItemType.delete),
    ],
    super.rightItems = const [
      BlockControlBarItem.standard(BlockControlBarItemType.refresh),
      BlockControlBarItem.standard(BlockControlBarItemType.query),
      BlockControlBarItem.standard(BlockControlBarItemType.divider),
      BlockControlBarItem.standard(BlockControlBarItemType.save),
      BlockControlBarItem.standard(BlockControlBarItemType.reset),
      BlockControlBarItem.standard(BlockControlBarItemType.divider),
      BlockControlBarItem.standard(BlockControlBarItemType.debugFilterCriteria),
      BlockControlBarItem.standard(BlockControlBarItemType.debugFormModel),
      // BlockControlBarItem.custom(
      //   tooltip: '',
      //   iconData: Icons.eighteen_mp,
      //   onPressed: (Block owner, BlockControlBarItemType itemType) {
      //     throw UnimplementError();
      //   },
      // ),
    ],
  });

  @override
  State<StatefulWidget> createState() => _BlockControlBarState();
}

class _BlockControlBarState extends _BaseControlBarState<
    Block, //
    BlockControlBarItemType,
    BlockControlBarItem,
    BlockControlBar> {
  @override
  ContextProviderViewType get type => ContextProviderViewType.controlBar;

  @override
  Shelf? _getRelatedModule() {
    return widget.block.shelf;
  }

  @override
  FocusRegionType getRegionType() {
    return FocusRegionType.controlBar;
  }

  @override
  String getUnitName() {
    return widget.block.name;
  }

  @override
  Block? get featureModel => widget.block;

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
  Widget? buildStandardButton(BlockControlBarItem item) {
    final type = item.type ?? BlockControlBarItemType.custom;
    switch (type) {
      case BlockControlBarItemType.divider:
        return ControlBarHelper.buildDivider();

      case BlockControlBarItemType.back:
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

      case BlockControlBarItemType.create:
        if (widget.block.formModel == null ||
            !widget.config.allowCreateButton) {
          return null;
        }
        final actionable = widget.block.checkBeforeCreateItemOnForm(
          checkAllow: true,
        );
        return ControlBarHelper.buildControlBarButton(
          context,
          style: widget.style,
          tooltip: type.formatTooltip("Create"),
          iconData: FaIconConstants.formCreateIconData,
          onAction: widget.block.blockCurrentItemModel.isPreparingFormCreation,
          onPressed: actionable.yes
              ? () async {
                  final result = await widget.block.prepareFormToCreateItem();
                  final NavigationIntent? intent = widget
                      .config.screenNavigationContext?.createNavigationIntent;
                  if (intent != null) {
                    widget.block._processNavigationIntent(
                      context,
                      result: result,
                      intent: intent,
                    );
                  }
                }
              : null,
        );
      case BlockControlBarItemType.duplicate:
        if (widget.block.formModel == null ||
            !widget.config.allowDuplicateButton) {
          return null;
        }
        final actionable = widget.block.checkBeforeDuplicateCurrentItem();
        return ControlBarHelper.buildControlBarButton(
          context,
          style: widget.style,
          tooltip: type.formatTooltip("Duplicate"),
          iconData: FaIconConstants.formDuplicateIconData,
          onAction: widget.block.blockCurrentItemModel.isPreparingFormCreation,
          onPressed: actionable.yes
              ? () async {
                  final result = await widget.block.duplicateCurrentItem();
                  final NavigationIntent? intent = widget.config
                      .screenNavigationContext?.duplicateNavigationIntent;
                  if (intent != null) {
                    widget.block._processNavigationIntent(
                      context,
                      result: result,
                      intent: intent,
                    );
                  }
                }
              : null,
        );
      case BlockControlBarItemType.edit:
        if (widget.block.formModel == null || !widget.config.allowEditButton) {
          return null;
        }
        final actionable = widget.block.checkBeforeEditCurrentItemOnForm();
        return ControlBarHelper.buildControlBarButton(
          context,
          style: widget.style,
          tooltip: type.formatTooltip("Edit"),
          iconData: FaIconConstants.formEditIconData,
          onAction: widget.block.blockCurrentItemModel.isRefreshingCurrentItem,
          onPressed: actionable.yes
              ? () async {
                  final result =
                      await widget.block.prepareFormToEditCurrentItem();
                  //
                  final NavigationIntent? intent = widget
                      .config.screenNavigationContext?.editNavigationIntent;
                  if (intent != null) {
                    widget.block._processNavigationIntent(
                      context,
                      result: result,
                      intent: intent,
                    );
                  }
                }
              : null,
        );
      case BlockControlBarItemType.delete:
        if (!widget.config.allowDeleteButton) return null;
        final actionable = widget.block.checkBeforeDeleteCurrentItem();
        return ControlBarHelper.buildControlBarButton(
          context,
          style: widget.style,
          tooltip: type.formatTooltip("Delete"),
          iconData: FaIconConstants.formDeleteIconData,
          customColor: actionable.yes ? widget.style.deleteIconColor : null,
          onAction: widget.block.isDeleting,
          onPressed: actionable.yes
              ? () async {
                  final result = await widget.block.deleteCurrentItem();
                  final NavigationIntent? intent = widget
                      .config.screenNavigationContext?.deleteNavigationIntent;
                  if (intent != null) {
                    widget.block._processNavigationIntent(
                      context,
                      result: result,
                      intent: intent,
                    );
                  }
                }
              : null,
        );
      case BlockControlBarItemType.save:
        if (widget.block.formModel == null || !widget.config.allowSaveButton) {
          return null;
        }
        final actionable = widget.block.checkBeforeSaveForm(
          // IMPORTANT: Avoid error:
          //  --> "setState() or markNeedsBuild() called during build.".
          checkValidate: false,
        );
        return ControlBarHelper.buildControlBarButton(
          context,
          style: widget.style,
          tooltip: type.formatTooltip("Save"),
          iconData: FaIconConstants.formSaveIconData,
          onAction: widget.block.__isSaving,
          onPressed: actionable.yes
              ? () async {
                  final result = await widget.block.formModel!.saveForm();
                  final NavigationIntent? intent = widget
                      .config.screenNavigationContext?.saveNavigationIntent;
                  if (intent != null) {
                    widget.block._processNavigationIntent(
                      context,
                      result: result,
                      intent: intent,
                    );
                  }
                }
              : null,
        );

      case BlockControlBarItemType.refresh:
        if (!widget.config.allowRefreshButton) return null;
        final actionable = widget.block.checkBeforeRefreshCurrentItem();
        return ControlBarHelper.buildControlBarButton(
          context,
          style: widget.style,
          tooltip: type.formatTooltip("Refresh Current Item"),
          iconData: FaIconConstants.formRefreshIconData,
          onAction: widget.block.blockCurrentItemModel.isRefreshingCurrentItem,
          onPressed:
              actionable.yes ? () => widget.block.refreshCurrentItem() : null,
        );

      case BlockControlBarItemType.reset:
        if (widget.block.formModel == null ||
            !widget.config.allowResetFormButton) {
          return null;
        }
        final actionable = widget.block.checkBeforeResetForm();
        return ControlBarHelper.buildControlBarButton(
          context,
          style: widget.style,
          tooltip: type.formatTooltip("Reset Form"),
          iconData: FaIconConstants.formResetIconData,
          onPressed:
              actionable.yes ? () => widget.block.formModel?.resetForm() : null,
        );

      case BlockControlBarItemType.query:
        if (!widget.config.allowQueryButton) return null;
        final actionable = widget.block.checkBeforeQuery();
        return ControlBarHelper.buildControlBarButton(
          context,
          style: widget.style,
          tooltip: type.formatTooltip("Re Query"),
          iconData: FaIconConstants.formQueryIconData,
          onAction: widget.block.isQuerying,
          onPressed: actionable.yes ? () => widget.block.query() : null,
        );

      case BlockControlBarItemType.debugFilterCriteria:
        if (!widget.config.allowDebugFilterCriteriaInspectorButton) return null;
        final actionable =
            widget.block.checkBeforeShowFilterCriteriaInspector();
        return ControlBarHelper.buildControlBarButton(
          context,
          style: widget.style,
          tooltip: type.formatTooltip("Debug Filter Criteria Inspector"),
          iconData: FaIconConstants.filterCriteriaIconData,
          onAction: false,
          onPressed: actionable.yes
              ? () async {
                  await widget.block.showDebugFilterCriteriaInspector();
                }
              : null,
        );

      case BlockControlBarItemType.debugFormModel:
        if (!widget.config.allowDebugFormModelInspectorButton) return null;
        Actionable actionable =
            widget.block.checkBeforeShowFormModelInspector();
        return ControlBarHelper.buildControlBarButton(
          context,
          style: widget.style,
          tooltip: type.formatTooltip("Debug Form Model Inspector"),
          iconData: FaIconConstants.formIconData,
          onAction: false,
          onPressed: actionable.yes
              ? () async {
                  await widget.block.showDebugFormModelInspector();
                }
              : null,
        );

      case BlockControlBarItemType.custom:
        return ControlBarHelper.buildControlBarButton(
          context,
          style: widget.style,
          tooltip: type.formatTooltip(item.tooltip ?? "Custom"),
          iconData: item.iconData ?? CupertinoIcons.question_diamond,
          onAction: false,
          onPressed: item.onPressed == null
              ? null
              : () {
                  item.onPressed!.call(widget.block, type);
                },
        );
    }
  }

  @override
  KeyEventResult onKeyEvent(FocusNode node, KeyEvent event) {
    // 1. Handle standard Up / Down / Home / End list navigation
    final navResult = _ViewFocusUtils.handleBlockItemsKeyEvent(
      block: widget.block,
      event: event,
    );
    if (navResult == KeyEventResult.handled) {
      return KeyEventResult.handled;
    }

    // 2. Handle Mnemonic Shortcuts (Alt+C, Alt+E, Alt+D, Alt+Q, Alt+R, etc.)
    return _BlockMnemonicHandler.handleKeyEvent(
      context: context,
      block: widget.block,
      screenNavigationContext: widget.config.screenNavigationContext,
      event: event,
    );
  }

  @override
  String getDebugLabel() {
    return "BlockControlBar(${widget.block.name})";
  }

  @override
  bool hasError() {
    return widget.block.hasError;
  }

  @override
  String getWidgetOwnerClassName() => getClassNameWithoutGenerics(widget.block);

  @override
  void addWidgetState({required bool isVisible}) => widget.block.ui
      ._addControlBarWidgetState(widgetState: this, isVisible: isVisible);

  @override
  void removeWidgetState() =>
      widget.block.ui._removeControlBarWidgetState(widgetState: this);

  @override
  void checkAndFreeMemory() =>
      FlutterArtist.storage._checkToRemoveShelf(widget.block.shelf);

  @override
  void executeAfterBuild() {}

  @override
  void setBuildingState({required bool isBuilding}) {}
}
