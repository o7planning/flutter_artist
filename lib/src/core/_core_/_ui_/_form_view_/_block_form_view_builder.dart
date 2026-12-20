part of '../../core.dart';

class BlockFormViewBuilder extends BaseFormViewBuilder<BlockFormModel> {
  @override
  final BlockFormViewConfig config;

  const BlockFormViewBuilder({
    required super.ownerClassInstance,
    required super.description,
    required super.formModel,
    required super.build,
    required BlockFormViewConfig? config,
    super.key,
  }) : config = config ?? const BlockFormViewConfig();

  @override
  State<StatefulWidget> createState() {
    return _BlockFormViewBuilderState();
  }
}

class _BlockFormViewBuilderState
    extends _BaseFormViewBuilderState<BlockFormViewBuilder, BlockFormModel> {
  @override
  ContextProviderViewType get type => ContextProviderViewType.form;

  @override
  Shelf? _getRelatedModule() {
    return widget.formModel.shelf;
  }

  @override
  FocusRegionType getRegionType() {
    return FocusRegionType.blockFormView;
  }

  @override
  String getUnitName() {
    return widget.formModel.name;
  }

  @override
  BlockFormModel? get featureModel => widget.formModel;

  @override
  BlockViewContext? get blockViewContext => BlockViewContext.form;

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
  Future<bool> handleSaveOnPop() async {
    final BlockFormSaveResult result = await widget.formModel.saveForm();
    return result.successForAll;
  }

  @override
  void checkAndFreeMemory() {
    FlutterArtist.storage._checkToRemoveShelf(widget.formModel.shelf);
  }

  @override
  KeyEventResult handleFormMnemonicKeyEvent(
    BuildContext context,
    KeyEvent event,
  ) {
    return _BlockMnemonicHandler.handleKeyEvent(
      context: context,
      block: widget.formModel.block,
      screenNavigationContext: widget.config.screenNavigationContext,
      event: event,
    );
  }

  @override
  String getDebugLabel() {
    return "BlockFormView(${widget.formModel.name})";
  }

  @override
  bool hasError() {
    if (hasForbiddenOnChanged) {
      return false;
    }
    return widget.formModel.hasError ||
        widget.formModel.block.blockCurrentItemModel.hasError;
  }

  @override
  List<_QuickSuggestionButton> createQuickSuggestionButtons(
    BuildContext context,
  ) {
    if (widget.formModel.hasError) {
      return [
        QuickSuggestionBarUtils.createBlockFormModelErrorButton(
          context,
          widget.formModel,
        ),
      ];
    }
    if (widget.formModel.block.blockCurrentItemModel.hasError) {
      return [
        QuickSuggestionBarUtils.createBlockCurrentItemErrorButton(
          context,
          widget.formModel.block.blockCurrentItemModel,
        ),
        QuickSuggestionBarUtils.createBlockRefreshCurrentItemButton(
          context,
          widget.formModel.block,
        ),
      ];
    }
    return [];
  }
}
