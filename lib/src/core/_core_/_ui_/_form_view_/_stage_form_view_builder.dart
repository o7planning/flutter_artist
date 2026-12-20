part of '../../core.dart';

class StageFormViewBuilder extends BaseFormViewBuilder<StageFormModel> {
  const StageFormViewBuilder({
    super.key,
    required super.ownerClassInstance,
    required super.description,
    required super.formModel,
    required super.build,
  });

  @override
  State<StatefulWidget> createState() {
    return _StageFormViewBuilderState();
  }

  @override
  FormViewConfig get config => const InternalFormViewConfig();
}

class _StageFormViewBuilderState
    extends _BaseFormViewBuilderState<StageFormViewBuilder, StageFormModel> {
  @override
  ContextProviderViewType get type => ContextProviderViewType.stageView;

  @override
  Activity? _getRelatedModule() {
    return widget.formModel.stage.activity;
  }

  @override
  FocusRegionType getRegionType() {
    return FocusRegionType.stageFormView;
  }

  @override
  String getUnitName() {
    return widget.formModel.name;
  }

  @override
  BaseFormModel? get featureModel => widget.formModel;

  @override
  BlockViewContext? get blockViewContext => null;

  @override
  ScalarViewContext? get scalarContextType => null;

  @override
  ProzessViewContext? get prozessViewContext => null;

  @override
  StageViewContext? get stageViewContext => StageViewContext.form;

  @override
  TaskViewContext? get taskViewContext => null;

  @override
  LovViewContext? get lovViewContext => null;

  @override
  Widget buildContent(BuildContext context) {
    // Guard clause: Ensure StageFormView is correctly placed inside a ProzessStageFormViewSwitcher.
    final isValid = _StageFormViewSwitcherScope.maybeOf(context) != null;
    if (!isValid) {
      return const ErrorMessageView(
        message:
            'StageFormView and StageFormViewBuilder must be child widgets of ProzessStageFormViewSwitcher!',
      );
    }
    return super.buildContent(context);
  }

  @override
  String getDebugLabel() {
    return "StageFormView(${widget.formModel.name})";
  }

  @override
  bool hasError() {
    if (hasForbiddenOnChanged) {
      return false;
    }
    return widget.formModel.hasError;
  }

  @override
  List<_QuickSuggestionButton> createQuickSuggestionButtons(
    BuildContext context,
  ) {
    return [
      QuickSuggestionBarUtils.createStageFormModelErrorButton(
        context,
        widget.formModel,
      ),
    ];
  }

  @override
  Future<bool> handleSaveOnPop() async {
    throw UnimplementedError("TODO: handleSaveOnPop");
  }

  @override
  void checkAndFreeMemory() {
    FlutterArtist.storage.desk
        ._checkToRemoveActivity(widget.formModel.stage.activity);
  }

  @override
  KeyEventResult handleFormMnemonicKeyEvent(
    BuildContext context,
    KeyEvent event,
  ) {
    final switcherScope = _StageFormViewSwitcherScope.maybeOf(context);
    return _ProzessMnemonicHandler.handleKeyEvent(
      context: context,
      prozess: widget.formModel.stage.prozess,
      screenNavigationContext: switcherScope?.screenNavigationContext,
      event: event,
    );
  }
}
