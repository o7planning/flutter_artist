part of '../core.dart';

/// Represents a standalone transactional unit of work within an Activity.
///
/// Lifecycle:
/// [TaskDataStatePending] -> (loads INIT_DATA) -> [TaskDataStateLoadedFresh]
/// -> (submission) -> [TaskDataStateSubmissionAttempted]
abstract class Task<
        INIT_DATA extends TaskInitData, //
        RESULT_DATA extends TaskResultData, //
        FORM_OUTPUT extends FormOutput> extends WorkNode<
        INIT_DATA, //
        RESULT_DATA, //
        FORM_OUTPUT>
    implements PrimaryFeatureModel, FormHost, MnemonicScope, ClassDefViewable {
  @override
  Map<String, Type> getGenericsInfoMap() {
    return {
      "INIT_DATA": INIT_DATA,
      "RESULT_DATA": RESULT_DATA,
      "FORM_OUTPUT": FORM_OUTPUT,
    };
  }

  final TaskConfig config;

  final TaskEffectiveConfig effectiveConfig;

  late final debug = _TaskDebugInfo(task: this);

  @override
  late final Activity activity;

  @override
  Activity get module => activity;

  @override
  Task<
      INIT_DATA, //
      RESULT_DATA,
      FORM_OUTPUT> get primaryModel => this;

  late final ui = _TaskUiComponents(task: this);

  @override
  TaskFormModel<
      INIT_DATA, //
      RESULT_DATA,
      FORM_OUTPUT,
      AdditionalFormRelatedData>? formModel;

  // ===========================================================================
  // EMBEDDED TASK STATE STORAGE
  // ===========================================================================

  TaskDataState _dataState = const TaskDataStatePending.initial();

  TaskDataState get dataState => _dataState;

  @override
  bool get hasForm => formModel != null;

  @override
  bool get hasError => _dataState.hasError;

  TaskErrorInfo? get errorInfo => _dataState.errorInfo;

  // ===========================================================================
  // DYNAMIC CONFIGURATION STATE
  // ===========================================================================

  bool _isReexecutionAllowed = false;

  bool _isMultipleSubmissionsAllowed = false;

  // ===========================================================================
  // Constructor
  // ===========================================================================

  Task({
    required super.name,
    super.description,
    this.config = const TaskConfig(),
    required this.formModel,
  }) : effectiveConfig = TaskEffectiveConfig.fromConfig(config) {
    formModel?._bindToTask(this);
  }

  // ===========================================================================

  XTask _createXTask({
    required XActivity xActivity,
    required XTaskFormModel<INIT_DATA, RESULT_DATA>? xTaskFormModel,
  }) {
    return XTask<
        INIT_DATA, //
        RESULT_DATA,
        FORM_OUTPUT>._(
      xActivity: xActivity,
      task: this,
      xTaskFormModel: xTaskFormModel,
    );
  }

  // ===========================================================================

  void _bindToActivity(Activity parentActivity) {
    activity = parentActivity;
  }

  @override
  void _refreshControlBars() {
    ui.refreshControlBars();
  }

  // ===========================================================================
  // UI & CONFIRMATION HOOKS
  // ===========================================================================

  @OverridableMethodAnnotation()
  CustomConfirmation? createCustomRestartConfirmation() {
    return null;
  }

  @OverridableMethodAnnotation()
  String get restartConfirmMessage =>
      "Are you sure you want to restart this task? "
      "All current progress and unsaved data will be cleared.";

  // ===========================================================================
  // ABSTRACT CONTRACTS
  // ===========================================================================

  @AbstractMethodAnnotation()
  Future<ApiResult<INIT_DATA>> performLoadInitData();

  @AbstractMethodAnnotation()
  Future<ApiResult<RESULT_DATA>> performSubmit({
    required INIT_DATA initData,
    required FORM_OUTPUT? formData,
  });

  @AbstractMethodAnnotation()
  Future<void> onTaskCompleted();

  /// Evaluates whether this Task can be restarted to reload data and reset progress.
  @AbstractMethodAnnotation()
  bool isReexecutionAllowed({required INIT_DATA initData});

  /// Evaluates whether this Task permits submitting new forms repeatedly
  /// without requiring a full restart.
  @AbstractMethodAnnotation()
  bool isMultipleSubmissionsAllowed({required INIT_DATA initData});

  // ===========================================================================
  // INTERNAL STATE RESET
  // ===========================================================================

  void _resetTaskStateInternal() {
    _dataState = const TaskDataStatePending.initial();
    // Clears _initData and _submitResultData inherited from WorkNode.
    _clearData();

    if (formModel != null) {
      formModel!._clearDataWithDataState(
        formDataState: const FormDataStatePending(),
      );
    }
  }

  // ===========================================================================
  // EXECUTION UNIT: _unitRestart
  // ===========================================================================

  @_ExecutionUnitMethodAnnotation()
  Future<void> _unitRestart({
    required ExecutionTrace executionTrace,
    required ExecutionUnitType executionUnitType,
    required XTask thisXTask,
    required TaskRestartIntent<INIT_DATA, RESULT_DATA> executionIntent,
  }) async {
    __assertThisXTask(thisXTask);
    thisXTask._createAndSetTaskIntentDone(
      lastIntentInfo: "Restart",
    );

    thisXTask.resetExecutionHints();

    executionTrace.addInfo(
      codeId: "#090100",
      shortDesc:
          "${debugObjHtml(this)} -> Begin ${executionUnitType.asDebugExecutionUnit()} (Restart Task)",
    );

    final executionResult = executionIntent.resultWrapper._setResult(
      TaskRestartResult<INIT_DATA, RESULT_DATA>(precheck: null),
      objectCaller: this,
      methodName: '_unitRestart',
    );

    void syncFormStateAfterTaskStateChange() {
      if (formModel == null) return;
      final newFormDataState = TaskFormDataStateUtils.calculateNewLazyDataState(
        currentFormDataState: formModel!.dataState,
        taskDataState: _dataState,
        hasInitData: _initData != null,
      );
      formModel!._formModelStructure._setFormDataState(
        formDataState: newFormDataState,
        error: null,
      );
    }

    TaskErrorInfo? taskErrorInfo;

    // 1. Reset Internal State
    try {
      executionTrace.addNonControllableCall(
        codeId: "#090140",
        caller: this,
        methodName: '_resetTaskStateInternal',
        suffixShortDesc: '',
      );
      _resetTaskStateInternal();
    } catch (e, stackTrace) {
      taskErrorInfo = TaskErrorInfo(
        taskErrorMethod: TaskErrorMethod.resetTaskStateInternal,
        error: e,
        errorStackTrace: stackTrace,
      );

      final ErrorInfo errorInfo = _handleError(
        module: module,
        methodName: "_resetTaskStateInternal",
        error: e,
        stackTrace: stackTrace,
        showSnackBar: true,
        tipDocument: null,
      );
      executionResult._setErrorInfo(errorInfo: errorInfo);
      _dataState = TaskDataStatePending.failed(errorInfo: taskErrorInfo);
      syncFormStateAfterTaskStateChange();
      return;
    }

    INIT_DATA? taskInitData;

    // 2. Fetch INIT_DATA
    try {
      __refreshLoadingInitDataState(isLoading: true);

      executionTrace.addControllableCall(
        codeId: "#090200",
        caller: this,
        methodName: "performLoadInitData",
        suffixShortDesc: "",
      );
      debug._performLoadInitDataCount++;

      final ApiResult<INIT_DATA> result = await performLoadInitData();
      result.throwIfError();
      taskInitData = result.data;

      if (taskInitData == null) {
        if (INIT_DATA == EmptyTaskInitData) {
          taskInitData = EmptyTaskInitData() as INIT_DATA;
        }
      }
      if (taskInitData == null) {
        throw AppError(
          errorMessage:
              "${getClassName(this)}.performLoadInitData() return null InitData",
        );
      }
    } catch (e, stackTrace) {
      taskErrorInfo = TaskErrorInfo(
        taskErrorMethod: TaskErrorMethod.performLoadInitData,
        error: e,
        errorStackTrace: stackTrace,
      );

      final ErrorInfo errorInfo = _handleError(
        module: null,
        methodName: "performLoadInitData",
        error: e,
        stackTrace: stackTrace,
        showSnackBar: true,
        tipDocument: null,
      );

      executionResult._setErrorInfo(errorInfo: errorInfo);
      _dataState = TaskDataStatePending.failed(errorInfo: taskErrorInfo);
      syncFormStateAfterTaskStateChange();

      executionTrace.addInfo(
        codeId: "#090500",
        shortDesc:
            "The ${debugObjHtml(this)}.performLoadInitData() method encountered an error!",
        errorInfo: errorInfo,
      );
      __refreshLoadingInitDataState(isLoading: false);
      return;
    }

    // 3.1 Evaluate Dynamic Rules via Initial Data
    try {
      executionTrace.addControllableCall(
        codeId: "#090600",
        caller: this,
        methodName: 'isReexecutionAllowed',
        suffixShortDesc: '',
      );
      _isReexecutionAllowed = isReexecutionAllowed(initData: taskInitData);
    } catch (e, stackTrace) {
      _isReexecutionAllowed = false;

      taskErrorInfo = TaskErrorInfo(
        taskErrorMethod: TaskErrorMethod.isReexecutionAllowed,
        error: e,
        errorStackTrace: stackTrace,
      );

      final ErrorInfo errorInfo = _handleError(
        module: module,
        methodName: "isReexecutionAllowed",
        error: e,
        stackTrace: stackTrace,
        showSnackBar: true,
        tipDocument: null,
      );

      executionResult._setErrorInfo(errorInfo: errorInfo);
      _dataState = TaskDataStatePending.failed(errorInfo: taskErrorInfo);
      syncFormStateAfterTaskStateChange();
      __refreshLoadingInitDataState(isLoading: false);
      return;
    }

    // 3.2 Evaluate Dynamic Rules via Initial Data
    try {
      executionTrace.addControllableCall(
        codeId: "#090720",
        caller: this,
        methodName: 'isMultipleSubmissionsAllowed',
        suffixShortDesc: '',
      );
      _isMultipleSubmissionsAllowed =
          isMultipleSubmissionsAllowed(initData: taskInitData);
    } catch (e, stackTrace) {
      _isMultipleSubmissionsAllowed = false;

      taskErrorInfo = TaskErrorInfo(
        taskErrorMethod: TaskErrorMethod.isMultipleSubmissionsAllowed,
        error: e,
        errorStackTrace: stackTrace,
      );

      final ErrorInfo errorInfo = _handleError(
        module: module,
        methodName: "isMultipleSubmissionsAllowed",
        error: e,
        stackTrace: stackTrace,
        showSnackBar: true,
        tipDocument: null,
      );

      executionResult._setErrorInfo(errorInfo: errorInfo);
      _dataState = TaskDataStatePending.failed(errorInfo: taskErrorInfo);
      syncFormStateAfterTaskStateChange();
      __refreshLoadingInitDataState(isLoading: false);
      return;
    }

    // 4. Commit State Transition
    _initData = taskInitData;
    _dataState = const TaskDataStateLoadedFresh();
    __refreshLoadingInitDataState(isLoading: false);

    executionTrace.addInfo(
      codeId: "#090240",
      shortDesc: "INIT_DATA loaded successfully.",
      parameters: {
        "initData": _initData,
        "dataState": _dataState,
        "isReexecutionAllowed": _isReexecutionAllowed,
        "isMultipleSubmissionsAllowed": _isMultipleSubmissionsAllowed,
      },
    );

    // 5. Coordinate FormModel Lifecycle
    if (formModel != null) {
      executionTrace.addInfo(
        codeId: "#090300",
        shortDesc: "Transitioning FormModel state.",
      );
      syncFormStateAfterTaskStateChange();
    }
  }

  // ===========================================================================
  // EXECUTION UNIT: _unitSubmit
  // ===========================================================================

  Future<void> _unitSubmit({
    required ExecutionTrace executionTrace,
    required ExecutionUnitType executionUnitType,
    required XTask<INIT_DATA, RESULT_DATA, FORM_OUTPUT> thisXTask,
    required TaskSubmitIntent<INIT_DATA, RESULT_DATA, FORM_OUTPUT>
        executionIntent,
  }) async {
    __assertThisXTask(thisXTask);
    thisXTask._createAndSetTaskIntentDone(
      lastIntentInfo: "Submit",
    );

    executionTrace.addInfo(
      codeId: "#093100",
      shortDesc:
          "${debugObjHtml(this)} -> Begin ${executionUnitType.asDebugExecutionUnit()} (Submit)",
    );

    final executionResult = executionIntent.resultWrapper._setResult(
      TaskSubmitResult<INIT_DATA, RESULT_DATA>(precheck: null),
      objectCaller: this,
      methodName: '_unitSubmit',
    );

    FORM_OUTPUT? formOutput;
    try {
      formOutput = formModel?._getFormOutput();
    } catch (e, stackTrace) {
      formOutput = null;
      final ErrorInfo errorInfo = _handleError(
        module: module,
        methodName: "convertToFormOutput",
        error: e,
        stackTrace: stackTrace,
        showSnackBar: true,
        tipDocument: null,
      );
      executionResult._setErrorInfo(errorInfo: errorInfo);
      //
      TaskErrorInfo taskErrorInfo = TaskErrorInfo(
        taskErrorMethod: TaskErrorMethod.convertToFormOutput,
        error: e,
        errorStackTrace: stackTrace,
      );
      _dataState = TaskDataStateSubmissionFailed(
        submissionErrorInfo: taskErrorInfo,
      );
      return;
    }
    try {
      ApiResult<RESULT_DATA> result = await performSubmit(
        initData: initData!,
        formData: formOutput,
      );
      result.throwIfError();
      final RESULT_DATA? data = result.data;
      if (data == null) {
        throw ApiError(
          errorMessage:
              "${getClassNameWithoutGenerics(this)}.performSubmit() return ResultData null",
        );
      }
      _submitResultData = data;
    } catch (e, stackTrace) {
      final ErrorInfo errorInfo = _handleError(
        module: module,
        methodName: "performSubmit",
        error: e,
        stackTrace: stackTrace,
        showSnackBar: true,
        tipDocument: null,
      );
      executionResult._setErrorInfo(errorInfo: errorInfo);
      //
      final TaskErrorInfo taskErrorInfo = TaskErrorInfo(
        taskErrorMethod: TaskErrorMethod.performSubmit,
        error: e,
        errorStackTrace: stackTrace,
      );
      _dataState = TaskDataStateSubmissionFailed(
        submissionErrorInfo: taskErrorInfo,
      );
      return;
    }
    // =======================================================================
    // AUTOMATIC SESSION ESTABLISHMENT (If this Task is a SessionEstablisher)
    // =======================================================================
    if (this is SessionEstablisher) {
      try {
        final ILoggedInUser? authenticatedUser =
            (this as SessionEstablisher).extractAuthenticatedUser();

        final bool sessionSuccess =
            await FlutterArtist.globalsManager._establishSessionFromWorkflow(
          executionTrace: executionTrace,
          workflowUnit: this,
          loggedInUser: authenticatedUser,
        );

        if (!sessionSuccess) {
          throw AppError(
            errorMessage:
                "Failed to initialize global user session and application data.",
          );
        }
      } catch (e, stackTrace) {
        final ErrorInfo errorInfo = _handleError(
          module: module,
          methodName: "establishSession",
          error: e,
          stackTrace: stackTrace,
          showSnackBar: true,
          tipDocument: null,
        );
        executionResult._setErrorInfo(errorInfo: errorInfo);
        final TaskErrorInfo taskErrorInfo = TaskErrorInfo(
          taskErrorMethod: TaskErrorMethod.performSubmit,
          error: e,
          errorStackTrace: stackTrace,
        );
        _dataState = TaskDataStateSubmissionFailed(
          submissionErrorInfo: taskErrorInfo,
        );
        return;
      }
    }
    // -------------------------------------------------------------------------
    // COMPLETE:
    // -------------------------------------------------------------------------
    _dataState = TaskDataStateCompleted();
    await __onTaskCompleted();
    //
  }

  Future<void> __onTaskCompleted() async {
    try {
      await onTaskCompleted();
    } catch (e, stackTrace) {
      final ErrorInfo errorInfo = _handleError(
        module: module,
        methodName: "onTaskCompleted",
        error: e,
        stackTrace: stackTrace,
        showSnackBar: true,
        tipDocument: null,
      );
    }
  }

  // ===========================================================================
  // PUBLIC CONTROLS
  // ===========================================================================

  Future<TaskRestartResult<INIT_DATA, RESULT_DATA>> restart({
    bool askConfirm = true,
  }) async {
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "restart",
      parameters: null,
      isLibMethod: true,
    );
    final bool checkAllowTrue = true;

    executionTrace.addNonControllableCall(
      codeId: "#114000",
      caller: this,
      methodName: "checkBeforeRestart",
      suffixShortDesc: "",
      parameters: {
        "checkAllow": checkAllowTrue,
      },
    );

    final Actionable<TaskRestartPrecheck> actionable = checkBeforeRestart(
      checkAllow: checkAllowTrue,
    );

    if (!actionable.yes) {
      // debug._deletionErrorCount++;
      _addErrorLogActionable(
        executionTrace: executionTrace,
        traceStepCodeId: "#114100",
        prefixShortDesc: 'checkBeforeRestart()',
        module: activity,
        actionableFalse: actionable,
        showErrSnackBar: true,
        tipDocument: null,
      );
      return TaskRestartResult<INIT_DATA, RESULT_DATA>(
        precheck: actionable.errCode,
      );
    }

    // 2. Confirm Dialog
    if (askConfirm) {
      bool confirm = await _showConfirmRestartTaskDialog();
      if (!confirm) {
        return TaskRestartResult(precheck: TaskRestartPrecheck.cancelled);
      }
    }

    final XActivity xActivity = _XActivityTaskRestart(task: this);
    final thisXTask = xActivity.findXTaskByName(name) as XTask<
        INIT_DATA, //
        RESULT_DATA,
        FORM_OUTPUT>;
    final TaskRestartIntent<
            INIT_DATA, //
            RESULT_DATA> executionIntent =
        thisXTask._createAndSetTaskIntentRestart();

    FlutterArtist._rootQueue._addXRootQueueItem(xRootQueueItem: xActivity);
    await FlutterArtist.executor._executeExecutionUnitQueue();

    return executionIntent.result;
  }

  // ***************************************************************************
  // ***************************************************************************

  bool isRestartAllowed() {
    return true;
  }

  // ***************************************************************************
  // ***************************************************************************

  Future<bool> _showConfirmRestartTaskDialog() async {
    final customConfirm = createCustomRestartConfirmation();

    if (customConfirm != null) {
      return await customConfirm(FlutterArtistCore.context);
    } else {
      return await TaskRestartConfirmDialog.show(
        context: FlutterArtistCore.context,
        task: this,
      );
    }
  }

  // ***************************************************************************

  @_PrecheckMethod()
  Actionable<ShowTaskInitDataInspectorPrecheck>
      checkBeforeShowInitDataInspector() {
    return ShowTaskInitDataInspectorPrecheckUtils
        .checkBeforeShowInitDataInspector(
      hasInitData: initData != null,
      loggedInUser: FlutterArtist.loggedInUser,
    );
  }

  // ***************************************************************************

  @_RootMethodAnnotation()
  Future<Actionable<ShowTaskInitDataInspectorPrecheck>>
      showDebugInitDataInspector({
    bool showErrorSnackBar = true,
  }) async {
    final Actionable<ShowTaskInitDataInspectorPrecheck> actionable =
        checkBeforeShowInitDataInspector();

    if (!actionable.yes) {
      if (showErrorSnackBar) {
        final ShowTaskInitDataInspectorPrecheck err = actionable.errCode!;
        this.showErrorSnackBar(
          message: err.message,
          errorDetails: err.details,
        );
      }
      return actionable;
    }
    final BuildContext context = FlutterArtistCore.context;
    await DataDebugDialog.show(
      context: context,
      title: '',
      targetObject: initData!,
    );
    return actionable;
  }

  // ***************************************************************************

  @_PrecheckMethod()
  Actionable<ShowTaskResultDataInspectorPrecheck>
      checkBeforeShowResultDataInspector() {
    return ShowTaskResultDataInspectorPrecheckUtils
        .checkBeforeShowResultDataInspector(
      hasResultData: submitResultData != null,
      loggedInUser: FlutterArtist.loggedInUser,
    );
  }

  // ***************************************************************************

  @_RootMethodAnnotation()
  Future<Actionable<ShowTaskResultDataInspectorPrecheck>>
      showDebugResultDataInspector({
    bool showErrorSnackBar = true,
  }) async {
    final Actionable<ShowTaskResultDataInspectorPrecheck> actionable =
        checkBeforeShowResultDataInspector();

    if (!actionable.yes) {
      if (showErrorSnackBar) {
        final ShowTaskResultDataInspectorPrecheck err = actionable.errCode!;
        this.showErrorSnackBar(
          message: err.message,
          errorDetails: err.details,
        );
      }
      return actionable;
    }
    final BuildContext context = FlutterArtistCore.context;
    await DataDebugDialog.show(
      context: context,
      title: '',
      targetObject: submitResultData!,
    );
    return actionable;
  }

  // ***************************************************************************

  @_IsAllowPrivateMethodAnnotation()
  CheckAllowResult __checkRestartAllowed() {
    try {
      bool allow = isRestartAllowed();
      return allow ? CheckAllowResult.allowed() : CheckAllowResult.notAllowed();
    } catch (e, stackTrace) {
      return CheckAllowResult.error(
        errorInfo: ErrorInfo.fromError(
          error: e,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  bool canRestart() {
    final Actionable<TaskRestartPrecheck> actionable =
        checkBeforeRestart(checkAllow: true);
    return actionable.yes;
  }

  // ***************************************************************************

  @_PrecheckMethod()
  Actionable<TaskRestartPrecheck> checkBeforeRestart({
    bool checkAllow = true,
  }) {
    return __checkBeforeRestart(
      checkBusy: true,
      checkAllow: checkAllow,
    );
  }

  // ***************************************************************************

  @_PrecheckPrivateMethod()
  Actionable<TaskRestartPrecheck> __checkBeforeRestart({
    required bool checkBusy,
    required bool checkAllow,
  }) {
    return TaskRestartPrecheckUtils.checkBeforeRestart(
      checkBusy: checkBusy,
      isBusy: FlutterArtist.isActionLocked,
      checkAllow: checkAllow,
      taskDataState: dataState,
      isReexecutionAllowed: _isReexecutionAllowed,
      checkRestartAllowed: () => __checkRestartAllowed(),
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Evaluates whether this Task permits submitting its current state based on
  /// execution business rules, task data states, and form validation constraints.
  @_PrecheckPrivateMethod()
  Actionable<TaskSubmitPrecheck> __checkBeforeSubmit({
    required bool checkBusy,
    required bool checkValidate,
  }) {
    return TaskSubmitPrecheckUtils.checkBeforeSubmit(
      checkBusy: checkBusy,
      isBusy: FlutterArtist.isActionLocked,
      checkValidate: checkValidate,
      taskDataState: dataState,
      hasForm: formModel != null,
      formDataState: formModel?.dataState,
      getActiveFormStates: formModel != null
          ? () => formModel!.ui._visibleFormBuilderStates
          : null,
    );
  }

  // ***************************************************************************

  /// Public entry point evaluating whether this Task permits submitting its current state.
  @_PrecheckMethod()
  Actionable<TaskSubmitPrecheck> checkBeforeSubmit({
    bool checkValidate = true,
  }) {
    return __checkBeforeSubmit(
      checkBusy: true,
      checkValidate: checkValidate,
    );
  }

  // ***************************************************************************

  bool canSubmit() {
    final Actionable<TaskSubmitPrecheck> actionable = checkBeforeSubmit(
      checkValidate: true,
    );
    return actionable.yes;
  }

  // ***************************************************************************
  // ***************************************************************************

  bool isPendingOrStale({required bool requiresVisible}) {
    final bool visible = ui.hasVisibleViews();
    if (requiresVisible && !visible) {
      return false;
    }
    return dataState.isPending || dataState.isLoadedStale;
  }

  void showTaskErrorViewerDialog(BuildContext context) {
    if (errorInfo != null) {
      ErrorViewerDialog.show(
        context: context,
        errorInfo: errorInfo!.toErrorInfo(),
      );
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  Future<TaskSubmitResult<INIT_DATA, RESULT_DATA>> submit() async {
    final BaseFormModel? currentForm = formModel;
    if (!FlutterArtist.executor.isBusy &&
        !FlutterArtist.isFieldChangeCycleActive &&
        (currentForm?._hasPendingTextDebounce ?? false)) {
      final bool flushedOk =
          await currentForm!._flushPendingTextFieldNow(sealCutout: true);
      if (!flushedOk) {
        final ErrorInfo? flushErrorInfo = switch (currentForm.dataState) {
          FormDataStateFatalError(:final errorInfo) => errorInfo,
          FormDataStateLoadedFresh(:final transientErrorInfo?) =>
            transientErrorInfo,
          _ => null,
        };
        if (flushErrorInfo != null) {
          final TaskSubmitResult<INIT_DATA, RESULT_DATA> failResult =
              TaskSubmitResult<INIT_DATA, RESULT_DATA>(precheck: null);
          failResult._setErrorInfo(errorInfo: flushErrorInfo);
          return failResult;
        }
      }
    }

    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "submit",
      parameters: {},
      isLibMethod: true,
    );

    executionTrace.addNonControllableCall(
      codeId: "#094000",
      caller: this,
      methodName: "checkBeforeSubmit",
      suffixShortDesc: "",
    );
    Actionable<TaskSubmitPrecheck> actionable = checkBeforeSubmit();

    if (!actionable.yes) {
      if (actionable.errCode == TaskSubmitPrecheck.formInvalidated) {
        formModel?.ui.focusFirstErrorField();
      }
      _addErrorLogActionable(
        executionTrace: executionTrace,
        traceStepCodeId: "#094100",
        prefixShortDesc: 'checkBeforeSubmit()',
        module: module,
        actionableFalse: actionable,
        showErrSnackBar: true,
        tipDocument: null,
      );
      return TaskSubmitResult(precheck: actionable.errCode);
    }

    final XActivity xActivity = _XActivityTaskSubmit(task: this);
    final xTask = xActivity.findXTaskByName(name)
        as XTask<INIT_DATA, RESULT_DATA, FORM_OUTPUT>;

    final TaskSubmitIntent<INIT_DATA, RESULT_DATA, FORM_OUTPUT>
        executionIntent = xTask._createAndSetTaskIntentSubmit();

    FlutterArtist._rootQueue._addXRootQueueItem(xRootQueueItem: xActivity);
    await FlutterArtist.executor._executeExecutionUnitQueue();
    return executionIntent.result;
  }

  // ***************************************************************************

  void _processNavigationIntent(
    BuildContext context, {
    required void result,
    required NavigationIntent intent,
  }) {
    // TODO..
  }

  // ***************************************************************************
  // ***************************************************************************

  @override
  bool isStateReadyForForm() {
    if (dataState.isPending || dataState.isLoadedStale) {
      return false;
    } else if (dataState.isLoadedFresh ||
        dataState.isCompleted ||
        dataState.isSubmissionFailed) {
      return true;
    } else {
      // Never run.
      throw UnimplementedError("Task: Never run");
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  @_PrecheckMethod()
  Actionable<TaskFormEnablePrecheck> checkFormEnable() {
    return __checkFormEnable();
  }

  @_PrecheckPrivateMethod()
  Actionable<TaskFormEnablePrecheck> __checkFormEnable() {
    return TaskFormEnablePrecheckUtils.checkFormEnable(
      checkBusy: true,
      isBusy: FlutterArtist.executor.isBusy,
      hasForm: formModel != null,
      taskDataState: dataState,
      formDataState: formModel?.dataState,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  @OverridableMethodAnnotation()
  bool isFormResetAllowed() {
    return true;
  }

  @_IsAllowPrivateMethodAnnotation()
  CheckAllowResult _checkFormResetAllowed() {
    try {
      bool allow = isFormResetAllowed();
      return allow ? CheckAllowResult.allowed() : CheckAllowResult.notAllowed();
    } catch (e, stackTrace) {
      return CheckAllowResult.error(
        errorInfo: ErrorInfo.fromError(
          error: e,
          stackTrace: stackTrace,
        ),
      );
    }
  }

  /// Checks whether the form of this task can be reset to its initial state.
  @_PrecheckMethod()
  Actionable<TaskFormResetPrecheck> checkBeforeResetForm({
    bool checkAllow = true,
  }) {
    return __checkBeforeResetForm(
      checkBusy: true,
      checkAllow: checkAllow,
    );
  }

  @_PrecheckPrivateMethod()
  Actionable<TaskFormResetPrecheck> __checkBeforeResetForm({
    required bool checkBusy,
    required bool checkAllow,
  }) {
    return TaskFormResetPrecheckUtils.checkBeforeResetForm(
      checkBusy: checkBusy,
      isBusy: FlutterArtist.isActionLocked,
      hasForm: formModel != null,
      taskDataState: dataState,
      formDataState: formModel?.dataState,
      isDirty: formModel?.isDirty() ?? false,
      checkAllow: checkAllow,
      checkFormResetAllowed: () => _checkFormResetAllowed(),
    );
  }

  /// Resets the form of this task to its initial state.
  @_RootMethodAnnotation()
  void resetForm() {
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "resetForm",
      parameters: null,
      isLibMethod: true,
    );

    final Actionable<TaskFormResetPrecheck> actionable = checkBeforeResetForm();

    if (!actionable.yes) {
      _addErrorLogActionable(
        executionTrace: executionTrace,
        traceStepCodeId: "#129100",
        prefixShortDesc: 'checkBeforeResetForm()',
        module: module,
        actionableFalse: actionable,
        showErrSnackBar: true,
        tipDocument: null,
      );
      return;
    }

    formModel!.resetForm();
  }

  // ***************************************************************************
  // ***************************************************************************

  @override
  @_PrecheckMethod()
  Actionable<ShowFormModelInspectorPrecheck>
      checkBeforeShowFormModelInspector() {
    if (formModel == null) {
      return Actionable.no(
        errCode: ShowFormModelInspectorPrecheck.noForm,
      );
    }
    return formModel!.checkBeforeShowFormModelInspector();
  }

  @override
  @_RootMethodAnnotation()
  Future<Actionable<ShowFormModelInspectorPrecheck>>
      showDebugFormModelInspector({
    bool showErrorSnackBar = true,
  }) async {
    final actionable = checkBeforeShowFormModelInspector();
    if (!actionable.yes) {
      if (showErrorSnackBar) {
        final ShowFormModelInspectorPrecheck err = actionable.errCode!;
        this.showErrorSnackBar(
          message: err.message,
          errorDetails: err.details,
        );
      }
      return actionable;
    }
    return await formModel!.showDebugFormModelInspector(
      locationInfo: getClassNameWithoutGenerics(this),
      showErrorSnackBar: showErrorSnackBar,
    );
  }

  // ***************************************************************************
  // ***************************************************************************
  // ***************************************************************************

  void _broadcastTaskHidden() {
    // TODO
  }

  // ***************************************************************************
  // ***************************************************************************
  // ***************************************************************************

  @override
  Widget buildDebugStateView({
    required bool vertical,
    bool showTitle = true,
  }) {
    return DebugTaskStateView(
      task: this,
      vertical: vertical,
      showTitle: showTitle,
      debugTaskOptions: const DebugTaskOptions(),
      debugFormOptions: const DebugFormOptions(),
    );
  }

  // ***************************************************************************
  // ***************************************************************************
  // ***************************************************************************

  void __assertThisXTask(XTask thisXTask) {
    if (thisXTask.task != this || thisXTask.name != name) {
      throw "Error Assert task: ${thisXTask.task} - $this";
    }
  }
}
