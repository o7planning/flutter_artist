part of '../../core.dart';

class ProzessControlBar extends BaseControlBar<
    Prozess, //
    ProzessControlBarItemType,
    ProzessControlBarItem> {
  final Prozess prozess;
  @override
  final ProzessControlBarConfig config;

  const ProzessControlBar({
    super.key,
    required super.ownerClassInstance,
    required super.description,
    required this.prozess,
    this.config = const ProzessControlBarConfig(),
    super.style,
    super.leftItems = const [
      ProzessControlBarItem.standard(ProzessControlBarItemType.back),
      ProzessControlBarItem.standard(ProzessControlBarItemType.divider),
      ProzessControlBarItem.standard(ProzessControlBarItemType.cancel),
      ProzessControlBarItem.standard(ProzessControlBarItemType.divider),
      ProzessControlBarItem.standard(
          ProzessControlBarItemType.moveToPreviousStage),
      ProzessControlBarItem.standard(ProzessControlBarItemType.moveToNextStage),
      ProzessControlBarItem.standard(ProzessControlBarItemType.divider),
      ProzessControlBarItem.standard(ProzessControlBarItemType.restartProzess),
      ProzessControlBarItem.standard(
          ProzessControlBarItemType.restartViewingStage),
    ],
    super.rightItems = const [
      ProzessControlBarItem.standard(
          ProzessControlBarItemType.submitViewingStage),
      ProzessControlBarItem.standard(ProzessControlBarItemType.divider),
      ProzessControlBarItem.standard(
          ProzessControlBarItemType.debugViewingStageFormModel),
      ProzessControlBarItem.standard(ProzessControlBarItemType.debugInspector),
    ],
  });

  @override
  State<StatefulWidget> createState() => _ProzessControlBarState();
}

class _ProzessControlBarState extends _BaseControlBarState<Prozess,
    ProzessControlBarItemType, ProzessControlBarItem, ProzessControlBar> {
  @override
  ContextProviderViewType get type => ContextProviderViewType.controlBar;

  @override
  Activity? _getRelatedModule() => widget.prozess.activity;

  @override
  FocusRegionType getRegionType() {
    return FocusRegionType.controlBar;
  }

  @override
  String getUnitName() {
    return widget.prozess.name;
  }

  @override
  Prozess? get featureModel => widget.prozess;

  @override
  BlockViewContext? get blockViewContext => null;

  @override
  ScalarViewContext? get scalarContextType => null;

  @override
  ProzessViewContext? get prozessViewContext =>
      widget.config.prozessViewContext;

  @override
  StageViewContext? get stageViewContext => null;

  @override
  TaskViewContext? get taskViewContext => null;

  @override
  LovViewContext? get lovViewContext => null;

  @override
  Widget? buildStandardButton(ProzessControlBarItem item) {
    final type = item.type ?? ProzessControlBarItemType.custom;

    switch (type) {
      case ProzessControlBarItemType.divider:
        return ControlBarHelper.buildDivider();

      case ProzessControlBarItemType.back:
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

      case ProzessControlBarItemType.cancel:
        if (!widget.config.allowCancelButton) return null;
        return ControlBarHelper.buildControlBarButton(
          context,
          style: widget.style,
          tooltip: type.formatTooltip("Cancel Prozess"),
          iconData: Icons.cancel_outlined,
          customColor: widget.style.deleteIconColor,
          onPressed: () async {
            widget.prozess.cancel();
            final NavigationIntent? intent =
                widget.config.screenNavigationContext?.cancelNavigationIntent;
            if (intent != null) {
              widget.prozess._processNavigationIntent(
                context,
                result: null,
                intent: intent,
              );
            } else if (Navigator.of(context).canPop()) {
              Navigator.of(context).maybePop();
            }
          },
        );

      case ProzessControlBarItemType.moveToPreviousStage:
        if (!widget.config.allowMoveToPreviousStageButton) return null;
        bool canMove = widget.prozess.canMoveToPreviousStage();
        return ControlBarHelper.buildControlBarButton(
          context,
          style: widget.style,
          tooltip: type.formatTooltip("Move to Previous Stage"),
          iconData: FaIconConstants.stagePreviousIconData,
          customColor: widget.style.activeIconColor,
          onPressed: canMove
              ? () async {
                  widget.prozess.moveToPreviousStage();
                }
              : null,
        );

      case ProzessControlBarItemType.moveToNextStage:
        if (!widget.config.allowMoveToNextStageButton) return null;
        bool canMove = widget.prozess.canMoveToNextStage();
        return ControlBarHelper.buildControlBarButton(
          context,
          style: widget.style,
          tooltip: type.formatTooltip("Move to Next Stage"),
          iconData: FaIconConstants.stageNextIconData,
          customColor: widget.style.activeIconColor,
          onPressed: canMove
              ? () async {
                  widget.prozess.moveToNextStage();
                }
              : null,
        );

      case ProzessControlBarItemType.restartProzess:
        if (!widget.config.allowRestartProzessButton) return null;
        return ControlBarHelper.buildControlBarButton(
          context,
          style: widget.style,
          tooltip: type.formatTooltip("Restart Prozess"),
          iconData: FaIconConstants.prozessRestartIconData,
          onPressed: () async {
            await widget.prozess.restart();
          },
        );

      case ProzessControlBarItemType.restartViewingStage:
        if (!widget.config.allowRestartViewingStageButton) return null;
        Actionable actionable = widget.prozess.checkBeforeViewingStageRestart();
        return ControlBarHelper.buildControlBarButton(
          context,
          style: widget.style,
          tooltip: type.formatTooltip("Restart Viewing Stage"),
          iconData: FaIconConstants.formRefreshIconData,
          onPressed: actionable.yes
              ? () {
                  widget.prozess.restartViewingStage();
                }
              : null,
        );

      case ProzessControlBarItemType.submitViewingStage:
        if (!widget.config.allowSubmitStageButton) return null;
        Actionable actionable = widget.prozess.checkBeforeViewingStageSubmit(
          // IMPORTANT: `checkValidate:false` to avoid error:
          // - setState() or markNeedsBuild() called during build.
          checkValidate: false,
        );
        return ControlBarHelper.buildControlBarButton(
          context,
          style: widget.style,
          tooltip: type.formatTooltip("Submit Viewing Stage"),
          iconData: FaIconConstants.submitIconData,
          onPressed: actionable.yes
              ? () async {
                  final result = await widget.prozess.submitViewingStage();
                  final NavigationIntent? intent = widget
                      .config
                      .screenNavigationContext
                      ?.submitViewingStageNavigationIntent;
                  if (intent != null && context.mounted) {
                    widget.prozess._processNavigationIntent(
                      context,
                      result: result,
                      intent: intent,
                    );
                  }
                }
              : null,
        );

      case ProzessControlBarItemType.debugViewingStageFormModel:
        if (!widget.config.allowDebugFormButton) return null;
        Actionable actionable =
            widget.prozess.checkBeforeShowViewingStageFormModelInspector();
        return ControlBarHelper.buildControlBarButton(
          context,
          style: widget.style,
          tooltip: type.formatTooltip("Debug Form Model Inspector"),
          iconData: FaIconConstants.formIconData,
          onAction: false,
          onPressed: actionable.yes
              ? () async {
                  await widget.prozess.showDebugViewingStageFormInspector();
                }
              : null,
        );

      case ProzessControlBarItemType.debugInspector:
        if (!widget.config.allowDebugInspectorButton) return null;
        return ControlBarHelper.buildControlBarButton(
          context,
          style: widget.style,
          tooltip: type.formatTooltip("Inspect Prozess Context"),
          iconData: FaIconConstants.prozessIconData,
          onPressed: () {
            widget.prozess.showDebugContextDataInspector();
          },
        );

      case ProzessControlBarItemType.custom:
        return ControlBarHelper.buildControlBarButton(
          context,
          style: widget.style,
          tooltip: type.formatTooltip(item.tooltip ?? "Custom"),
          iconData: item.iconData ?? CupertinoIcons.question_diamond,
          onPressed: item.onPressed == null
              ? null
              : () => item.onPressed!(widget.prozess, type),
        );
    }
  }

  @override
  String getDebugLabel() {
    return "ProzessControlBar(${widget.prozess.name})";
  }

  @override
  bool hasError() {
    return widget.prozess.hasError;
  }

  @override
  String getWidgetOwnerClassName() =>
      getClassNameWithoutGenerics(widget.prozess);

  @override
  void addWidgetState({required bool isVisible}) =>
      widget.prozess.ui._addControlBarWidgetState(
        widgetState: this,
        isVisible: isVisible,
      );

  @override
  void removeWidgetState() =>
      widget.prozess.ui._removeControlBarWidgetState(widgetState: this);

  @override
  void checkAndFreeMemory() => FlutterArtist.storage.desk
      ._checkToRemoveActivity(widget.prozess.activity);

  @override
  void executeAfterBuild() {}

  @override
  void setBuildingState({required bool isBuilding}) {}
}
