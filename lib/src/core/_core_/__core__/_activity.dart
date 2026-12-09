part of '../core.dart';

abstract class Activity extends FeatureModule {
  Activity get activity => this;

  late final ActivityStructure _activityStruct;

  late final debug = _ActivityDebugInfo(activity: this);

  late final ActivityConfig config;
  late final ActivityEffectiveConfig effectiveConfig;

  String? get description => _activityStruct.description;

  final Map<String, Task> __taskMap = {};
  final List<Task> _tasks = [];

  List<Task> get tasks => List.unmodifiable(_tasks);

  final Map<String, Prozess> __prozessMap = {};
  final List<Prozess> _prozesses = [];

  List<Prozess> get prozesses => List.unmodifiable(_prozesses);

  final List<TaskFormModel> _allTaskFormModels = [];
  final List<StageFormModel> _allStageFormModels = [];

  late final int _activityLocalId = __activitySequence++;

  @override
  String get name => FlutterArtist.storage.desk._getActivityName(runtimeType);

  String get activityId => "${name}_$_activityLocalId";

  @override
  late final ui = _ActivityUiComponents(activity: this);

  Activity() {
    __onInit();
  }

  // ***************************************************************************
  // ***************************************************************************

  void __onInit() {
    _activityStruct = defineActivityStructure();
    config = _activityStruct._config;
    effectiveConfig =
        ActivityEffectiveConfig._fromConfig(_activityStruct._config);

    //
    // 1. Tasks Registration:
    //
    for (Task task in _activityStruct.tasks) {
      if (__isTaskAlreadyBound(task)) {
        String existingOwnerInfo = __describeBoundTask(task);
        throw AppFatalErrorUtils.___registerError(
          "Duplicate or reused Task instance '${getClassName(task)}' "
              "(name: '${task.name}') detected in '${getClassName(this)}'.\n"
              "This Task instance is already bound ($existingOwnerInfo).\n"
              "Always instantiate a new Task directly inside "
              "${getClassName(
              this)}.defineActivityStructure() and never reuse the same instance.",
        );
      }
      if (__taskMap.containsKey(task.name)) {
        throw AppFatalErrorUtils.___registerError(
          "Duplicate Task '${task.name}' in '${getClassName(this)}'\n"
              "Double-check ${getClassName(
              this)}.defineActivityStructure() method",
        );
      }
      if (task.formModel != null) {
        if (__isTaskFormModelAlreadyBound(task.formModel!, task)) {
          String existingOwnerInfo =
          __describeBoundTaskFormModel(task.formModel!);
          throw AppFatalErrorUtils.___registerError(
            "Duplicate or reused TaskFormModel instance '${getClassName(
                task.formModel)}' "
                "on Task '${task.name}' in '${getClassName(this)}'.\n"
                "This TaskFormModel instance is already bound ($existingOwnerInfo).\n"
                "Always instantiate a new TaskFormModel directly inside "
                "${getClassName(
                this)}.defineActivityStructure() and never reuse the same instance across Tasks.",
          );
        }
      }

      __taskMap[task.name] = task;
      _tasks.add(task);
      task._bindToActivity(this);

      if (task.formModel != null) {
        _allTaskFormModels.add(task.formModel!);
      }
    }

    //
    // 2. Prozesses & Stages Registration:
    //
    for (Prozess prozess in _activityStruct.prozesses) {
      if (__isProzessAlreadyBound(prozess)) {
        String existingOwnerInfo = __describeBoundProzess(prozess);
        throw AppFatalErrorUtils.___registerError(
          "Duplicate or reused Prozess instance '${getClassName(prozess)}' "
              "(name: '${prozess.name}') detected in '${getClassName(this)}'.\n"
              "This Prozess instance is already bound ($existingOwnerInfo).\n"
              "Always instantiate a new Prozess directly inside "
              "${getClassName(
              this)}.defineActivityStructure() and never reuse the same instance.",
        );
      }
      if (__prozessMap.containsKey(prozess.name)) {
        throw AppFatalErrorUtils.___registerError(
          "Duplicate Prozess '${prozess.name}' in '${getClassName(this)}'\n"
              "Double-check ${getClassName(
              this)}.defineActivityStructure() method",
        );
      }

      // Guard Stage & StageFormModel instances BEFORE prozess._bindToActivity(this)
      // triggers late-final bindings on stages and their form models.
      final List<Stage> seenStagesInProzess = [];
      for (Stage stage in prozess.orderedStages) {
        if (seenStagesInProzess.any((s) => identical(s, stage)) ||
            __isStageAlreadyBound(stage, prozess)) {
          String existingOwnerInfo = __describeBoundStage(stage);
          throw AppFatalErrorUtils.___registerError(
            "Duplicate or reused Stage instance '${getClassName(stage)}' "
                "(name: '${stage.name}') detected in Prozess '${prozess
                .name}' of '${getClassName(this)}'.\n"
                "This Stage instance is already bound ($existingOwnerInfo).\n"
                "Always instantiate a new Stage directly inside the Prozess definition and never reuse the same instance.",
          );
        }
        seenStagesInProzess.add(stage);

        if (stage.formModel != null) {
          if (__isStageFormModelAlreadyBound(stage.formModel!, stage)) {
            String existingOwnerInfo =
            __describeBoundStageFormModel(stage.formModel!);
            throw AppFatalErrorUtils.___registerError(
              "Duplicate or reused StageFormModel instance '${getClassName(
                  stage.formModel)}' "
                  "on Stage '${stage.name}' in Prozess '${prozess
                  .name}' of '${getClassName(this)}'.\n"
                  "This StageFormModel instance is already bound ($existingOwnerInfo).\n"
                  "Always instantiate a new StageFormModel directly inside the Stage definition "
                  "and never reuse the same instance across Stages.",
            );
          }
        }
      }

      __prozessMap[prozess.name] = prozess;
      _prozesses.add(prozess);
      prozess._bindToActivity(this);

      // Register Stage Form Models
      for (Stage stage in prozess.orderedStages) {
        if (stage.formModel != null) {
          _allStageFormModels.add(stage.formModel!);
        }
      }
    }
  }

  // ***************************************************************************
  // INSTANCE REUSE / DOUBLE-BINDING GUARDS
  // ***************************************************************************

  bool __isTaskAlreadyBound(Task task) {
    if (__taskMap.values.any((t) => identical(t, task))) {
      return true;
    }
    try {
      task.activity;
      return true;
    } on Error {
      return false;
    }
  }

  String __describeBoundTask(Task task) {
    try {
      return "activity: '${task.activity.name}', taskName: '${task.name}'";
    } on Error {
      return "already registered in current Activity";
    }
  }

  bool __isTaskFormModelAlreadyBound(TaskFormModel formModel,
      Task expectedOwnerTask,) {
    if (_allTaskFormModels.any((f) => identical(f, formModel))) {
      return true;
    }
    try {
      return !identical(formModel.task, expectedOwnerTask);
    } on Error {
      return false;
    }
  }

  String __describeBoundTaskFormModel(TaskFormModel formModel) {
    try {
      return "activity: '${formModel.activity.name}', taskName: '${formModel
          .task.name}'";
    } on Error {
      return "already bound to another Task";
    }
  }

  bool __isProzessAlreadyBound(Prozess prozess) {
    if (__prozessMap.values.any((p) => identical(p, prozess))) {
      return true;
    }
    try {
      prozess.activity;
      return true;
    } on Error {
      return false;
    }
  }

  String __describeBoundProzess(Prozess prozess) {
    try {
      return "activity: '${prozess.activity.name}', prozessName: '${prozess
          .name}'";
    } on Error {
      return "already registered in current Activity";
    }
  }

  bool __isStageAlreadyBound(Stage stage,
      Prozess expectedOwnerProzess,) {
    for (Prozess existingProzess in _prozesses) {
      if (existingProzess.orderedStages.any((s) => identical(s, stage))) {
        return true;
      }
    }
    try {
      return !identical(stage.prozess, expectedOwnerProzess);
    } on Error {
      return false;
    }
  }

  String __describeBoundStage(Stage stage) {
    try {
      return "activity: '${stage.activity.name}', prozess: '${stage.prozess
          .name}', stageName: '${stage.name}'";
    } on Error {
      return "already bound to another Prozess";
    }
  }

  bool __isStageFormModelAlreadyBound(StageFormModel formModel,
      Stage expectedOwnerStage,) {
    if (_allStageFormModels.any((f) => identical(f, formModel))) {
      return true;
    }
    try {
      return !identical(formModel.stage, expectedOwnerStage);
    } on Error {
      return false;
    }
  }

  String __describeBoundStageFormModel(StageFormModel formModel) {
    try {
      return "activity: '${formModel.activity.name}', stageName: '${formModel
          .stage.name}'";
    } on Error {
      return "already bound to another Stage";
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  Task? findTask(String taskName) {
    return __taskMap[taskName];
  }

  Prozess? findProzess(String flowName) {
    return __prozessMap[flowName];
  }

  // ***************************************************************************
  // ***************************************************************************

  ActivityStructure defineActivityStructure();

  @override
  String toString() {
    return "${getClassName(this)}($name)";
  }

  // ***************************************************************************
  // ***************************************************************************

  // LOGIC: #0000 (Same as Shelf._dispatchNaturalQuery())
  Future<void> _dispatchNaturalExecution({
    required ExecutionTrace executionTrace,
  }) async {
    debug._lazyLoadId++;
    //
    executionTrace.addInfo(
      codeId: "#001000",
      shortDesc:
      "Find lazy model-components (stage, task) that are in a state where they need to execute or load data.",
    );
    //
    // Natural Execute:
    //
    final XActivity xActivity =
    _XActivityActivityNaturalExec(activity: activity);
    try {
      executionTrace.addInfo(
        codeId: "#001100",
        shortDesc: "Create ${debugObjHtml(xActivity)} for <b>Natural-Load</b>.",
        note:
        "<b>XActivity</b> is a <b>RootQueueItem</b> and contains multiple <b>Execution Units</b>.",
      );
      executionTrace.addNonControllableCall(
        codeId: "#001120",
        caller: xActivity,
        methodName: "_initExecExecutionUnits",
        suffixShortDesc: "",
      );
      //
      executionTrace.addInfo(
        codeId: "#001160",
        shortDesc:
        "Add ${debugObjHtml(xActivity)} (RootQueueItem) to <b>Root-Queue</b>.",
      );
      FlutterArtist._rootQueue._addXRootQueueItem(xRootQueueItem: xActivity);
      //
      executionTrace.addNonControllableCall(
        codeId: "#001200",
        caller: FlutterArtist.executor,
        methodName: "_executeExecutionUnitQueue",
        suffixShortDesc:
        "To execute <b>RootQueueItem(s)</b> on the queue and its <b>Execution Units</b>...",
      );
      await FlutterArtist.executor._executeExecutionUnitQueue();
    } finally {
      // Nothing
    }
  }
}
