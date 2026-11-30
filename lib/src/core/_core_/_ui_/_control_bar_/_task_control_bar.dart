part of '../../core.dart';

class TaskControlBar extends BaseControlBar<
    Task, //
    TaskControlBarItemType,
    TaskControlBarItem> {
  final Task task;
  @override
  final TaskControlBarConfig config;

  const TaskControlBar({
    super.key,
    required super.ownerClassInstance,
    required super.description,
    required this.task,
    this.config = const TaskControlBarConfig(),
    super.style,
    super.leftItems = const [
      TaskControlBarItem.standard(TaskControlBarItemType.back),
      TaskControlBarItem.standard(TaskControlBarItemType.divider),
      TaskControlBarItem.standard(TaskControlBarItemType.restart),
    ],
    super.rightItems = const [
      TaskControlBarItem.standard(TaskControlBarItemType.reset),
      TaskControlBarItem.standard(TaskControlBarItemType.submit),
      TaskControlBarItem.standard(TaskControlBarItemType.divider),
      TaskControlBarItem.standard(TaskControlBarItemType.debugFormModel),
    ],
  });

  @override
  State<StatefulWidget> createState() => _TaskControlBarState();
}

class _TaskControlBarState extends _BaseControlBarState<
    Task, //
    TaskControlBarItemType,
    TaskControlBarItem,
    TaskControlBar> {
  @override
  ContextProviderViewType get type => ContextProviderViewType.controlBar;

  @override
  Activity? _getRelatedModule() => widget.task.activity;

  @override
  FocusRegionType getRegionType() {
    return FocusRegionType.controlBar;
  }

  @override
  String getUnitName() {
    return widget.task.name;
  }

  @override
  Task? get featureModel => widget.task;

  @override
  BlockViewContext? get blockViewContext => null;

  @override
  ScalarViewContext? get scalarContextType => null;

  @override
  ProzessViewContext? get prozessViewContext => null;

  @override
  StageViewContext? get stageViewContext => null;

  @override
  TaskViewContext? get taskViewContext => widget.config.taskViewContext;

  @override
  LovViewContext? get lovViewContext => null;

  @override
  Widget? buildStandardButton(TaskControlBarItem item) {
    final type = item.type ?? TaskControlBarItemType.custom;

    switch (type) {
      case TaskControlBarItemType.divider:
        return ControlBarHelper.buildDivider();

      case TaskControlBarItemType.back:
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

      case TaskControlBarItemType.reset:
        if (!widget.config.allowResetButton) {
          return null;
        }
        final actionable = widget.task.checkBeforeResetForm(
          checkAllow: true,
        );
        return ControlBarHelper.buildControlBarButton(
          context,
          style: widget.style,
          tooltip: type.formatTooltip("Reset Form"),
          iconData: FaIconConstants.formResetIconData,
          onAction: false,
          onPressed: actionable.yes
              ? () {
                  widget.task.resetForm();
                }
              : null,
        );

      case TaskControlBarItemType.submit:
        if (!widget.config.allowSubmitButton) {
          return null;
        }
        final actionable = widget.task.checkBeforeSubmit(
          // IMPORTANT: Avoid error:
          //  "setState() or markNeedsBuild() called during build.".
          checkValidate: false,
        );
        return ControlBarHelper.buildControlBarButton(
          context,
          style: widget.style,
          tooltip: type.formatTooltip("Submit"),
          iconData: FaIconConstants.submitIconData,
          onAction: widget.task.__isSubmitting,
          onPressed: actionable.yes
              ? () async {
                  final result = await widget.task.submit();
                  final NavigationIntent? intent = widget
                      .config.screenNavigationContext?.submitNavigationIntent;
                  if (intent != null) {
                    widget.task._processNavigationIntent(
                      context,
                      result: result,
                      intent: intent,
                    );
                  }
                }
              : null,
        );

      case TaskControlBarItemType.restart:
        if (!widget.config.allowRestartButton) {
          return null;
        }
        final actionable = widget.task.checkBeforeRestart(
          checkAllow: true,
        );
        return ControlBarHelper.buildControlBarButton(
          context,
          style: widget.style,
          tooltip: type.formatTooltip("Restart Task"),
          iconData: FaIconConstants.taskRestartIconData,
          onAction: widget.task.isLoadingInitData,
          onPressed: actionable.yes
              ? () async {
                  final result = await widget.task.restart();
                  final NavigationIntent? intent = widget
                      .config.screenNavigationContext?.restartNavigationIntent;
                  if (intent != null) {
                    widget.task._processNavigationIntent(
                      context,
                      result: result,
                      intent: intent,
                    );
                  }
                }
              : null,
        );

      case TaskControlBarItemType.debugFormModel:
        if (!widget.config.allowDebugFormModelInspectorButton) return null;
        Actionable actionable = widget.task.checkBeforeShowFormModelInspector();
        return ControlBarHelper.buildControlBarButton(
          context,
          style: widget.style,
          tooltip: type.formatTooltip("Debug Form Model Inspector"),
          iconData: FaIconConstants.formIconData,
          onAction: false,
          onPressed: actionable.yes
              ? () async {
                  await widget.task.showDebugFormModelInspector();
                }
              : null,
        );

      case TaskControlBarItemType.custom:
        return ControlBarHelper.buildControlBarButton(
          context,
          style: widget.style,
          tooltip: type.formatTooltip(item.tooltip ?? "Custom"),
          iconData: item.iconData ?? CupertinoIcons.question_diamond,
          onPressed: item.onPressed == null
              ? null
              : () => item.onPressed!(widget.task, type),
        );
    }
  }

  @override
  String getDebugLabel() {
    return "TaskControlBar(${widget.task.name})";
  }

  @override
  bool hasError() {
    return widget.task.hasError;
  }

  @override
  String getWidgetOwnerClassName() => getClassNameWithoutGenerics(widget.task);

  @override
  void addWidgetState({required bool isVisible}) =>
      widget.task.ui._addControlBarWidgetState(
        widgetState: this,
        isVisible: isVisible,
      );

  @override
  void removeWidgetState() =>
      widget.task.ui._removeControlBarWidgetState(widgetState: this);

  @override
  void checkAndFreeMemory() =>
      FlutterArtist.storage.desk._checkToRemoveActivity(widget.task.activity);

  @override
  void executeAfterBuild() {}

  @override
  void setBuildingState({required bool isBuilding}) {}
}
