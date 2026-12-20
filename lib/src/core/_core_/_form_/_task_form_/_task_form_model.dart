part of '../../core.dart';

/// Form model specifically bound to a standalone [Task].
abstract class TaskFormModel<
        INIT_DATA extends TaskInitData,
        RESULT_DATA extends TaskResultData,
        FORM_OUTPUT extends FormOutput,
        ADDITIONAL_FORM_RELATED_DATA extends AdditionalFormRelatedData>
    extends WorkNodeFormModel<
        INIT_DATA, //
        RESULT_DATA,
        FORM_OUTPUT,
        ADDITIONAL_FORM_RELATED_DATA> {
  @override
  Map<String, Type> getGenericsInfoMap() {
    return {
      "INIT_DATA": INIT_DATA,
      "RESULT_DATA": RESULT_DATA,
      "FORM_OUTPUT": FORM_OUTPUT,
      "ADDITIONAL_FORM_RELATED_DATA": ADDITIONAL_FORM_RELATED_DATA,
    };
  }

  late final Task<
      INIT_DATA, //
      RESULT_DATA,
      FORM_OUTPUT> task;

  @override
  Task<
      INIT_DATA, //
      RESULT_DATA,
      FORM_OUTPUT> get primaryModel => task;

  @override
  String get name => task.name;

  @override
  Task get host => task;

  @override
  Activity get activity => task.activity;

  @override
  Activity get module => task.module;

  @override
  INIT_DATA? get initData => task.initData;

  @override
  String get pathInfo => "${activity.name} > ${task.name} > task-form";

  // ===========================================================================

  TaskFormModel({super.config});

  // ===========================================================================

  void _bindToTask(
    Task<INIT_DATA, RESULT_DATA, FORM_OUTPUT> parentTask,
  ) {
    task = parentTask;
  }

  // ***************************************************************************

  XTaskFormModel<INIT_DATA, RESULT_DATA> _createXTaskFormModel({
    required FormPatch? formPatch,
  }) {
    return XTaskFormModel<INIT_DATA, RESULT_DATA>._(
      formModel: this,
      formPatch: formPatch,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  @override
  Actionable<TaskFormEnablePrecheck> checkFormEnable() {
    return task.checkFormEnable();
  }

  // ***************************************************************************
  // ***************************************************************************

  @override
  void _refreshControlBars() => task.ui.refreshControlBars();

  // ===========================================================================
  // EXECUTION INTENT DISPATCHERS & HANDLERS
  // ===========================================================================

  @override
  Future<void> _onChangeFromFormView({
    required Map<String, dynamic> formKeyInstantValuesInUI,
  }) async {
    final XActivity xActivity = _XActivityFormViewChange(formModel: this);
    XTask xTask = xActivity.findXTaskByName(task.name)!;
    xTask.xTaskFormModel!._createAndSetFormModelExecutionIntentViewChange(
      formKeyInstantValuesInUI: formKeyInstantValuesInUI,
    );
    FlutterArtist._rootQueue._addXRootQueueItem(xRootQueueItem: xActivity);
    await FlutterArtist.executor._executeExecutionUnitQueue(showOverlay: false);
  }

  // ***************************************************************************
  // ***************************************************************************

  @_ExecutionUnitMethodAnnotation()
  @_FormViewChangeAnnotation()
  Future<bool> _unitFormViewChanged({
    required ExecutionTrace executionTrace,
    required ExecutionUnitType executionUnitType,
    required XTaskFormModel thisXTaskFormModel,
    required FormModelViewChangeIntent executionIntent,
  }) async {
    __assertThisXTaskFormModel(thisXTaskFormModel);
    thisXTaskFormModel._createAndSetFormModelExecutionIntentDone();

    executionIntent.resultWrapper._setResult(
      FormModelViewChangedResult(),
      objectCaller: this,
      methodName: '_unitFormViewChanged',
    );

    await _startNewFormActivity(
      executionTrace: executionTrace,
      formPatch: null,
      activityType: FormActivityType.updateFromFormView,
      formKeyInstantValuesInUI: executionIntent.formKeyInstantValuesInUI,
    );
    return true;
  }

  // ***************************************************************************
  // ***************************************************************************

  @_ExecutionUnitMethodAnnotation()
  @_TaskFormModelLoadDataAnnotation()
  Future<bool> _unitLoadFormData({
    required ExecutionTrace executionTrace,
    required ExecutionUnitType executionUnitType,
    required XTaskFormModel thisXTaskFormModel,
    required FormModelDataLoadIntent executionIntent,
  }) async {
    __assertThisXTaskFormModel(thisXTaskFormModel);

    thisXTaskFormModel._createAndSetFormModelExecutionIntentDone();

    final executionResult = executionIntent.resultWrapper._setResult(
      FormModelDataLoadResult(),
      objectCaller: this,
      methodName: '_unitLoadFormData',
    );

    final visibleX = ui.hasVisibleViews();
    final thisFormDataState = dataState;
    final bool forceReloadForm = switch (thisXTaskFormModel.formLoadHint) {
      FormLoadHint.force => true,
      FormLoadHint.forceIfNeed => (thisFormDataState.isPending ||
          thisFormDataState.isFatalError ||
          thisFormDataState.isLoadedStale),
      FormLoadHint.auto => visibleX &&
          (thisFormDataState.isPending ||
              thisFormDataState.isFatalError ||
              thisFormDataState.isLoadedStale),
    };

    if (!forceReloadForm) {
      if (!dataState.isLoaded) {
        _clearDataWithDataState(formDataState: const FormDataStatePending());
      }
      return true;
    }

    if (!_isExecutingFormHookCycle) {
      _cancelPendingTextFieldDebounce();
    }

    final FormPatch? formPatch = thisXTaskFormModel.formPatch;
    final bool success = await _startNewFormActivity(
      executionTrace: executionTrace,
      formPatch: formPatch,
      activityType: FormActivityType.startCreatingOrEditing,
      formKeyInstantValuesInUI: null,
    );
    if (!success) {
      final ErrorInfo? fatalErrorInfo = switch (dataState) {
        FormDataStateFatalError(:final errorInfo) => errorInfo,
        _ => null,
      };
      if (fatalErrorInfo != null) {
        executionResult._setErrorInfo(errorInfo: fatalErrorInfo);
      }
    }
    return success;
  }

  // ***************************************************************************
  // ***************************************************************************

  @_ExecutionUnitMethodAnnotation()
  @_FormModelPatchFormFieldsAnnotation()
  Future<bool> _unitPatchFormFields({
    required ExecutionTrace executionTrace,
    required ExecutionUnitType executionUnitType,
    required XTaskFormModel thisXTaskFormModel,
    required FormModelPatchFormFieldsIntent executionIntent,
  }) async {
    __assertThisXTaskFormModel(thisXTaskFormModel);
    thisXTaskFormModel._createAndSetFormModelExecutionIntentDone();

    executionIntent.resultWrapper._setResult(
      FormModelPatchFormFieldsResult(),
      objectCaller: this,
      methodName: '_unitPatchFormFields',
    );

    await _startNewFormActivity(
      executionTrace: executionTrace,
      formPatch: executionIntent.formPatch,
      activityType: FormActivityType.patchFormFields,
      formKeyInstantValuesInUI: null,
    );
    return true;
  }

  // ***************************************************************************
  // ***************************************************************************

  @_RootMethodAnnotation()
  @_FormModelPatchFormFieldsAnnotation()
  Future<FormModelPatchFormFieldsResult> patchFormFields({
    required FormPatch formPatch,
  }) async {
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "patchFormFields",
      parameters: null,
      isLibMethod: true,
    );
    //
    final bool checkBusyTrue = true;
    executionTrace.addNonControllableCall(
      codeId: "#112000",
      caller: this,
      methodName: "_checkBeforePatchFormFields",
      suffixShortDesc: "",
      parameters: {
        "checkBusy": checkBusyTrue,
      },
    );

    final Actionable<FormModelPatchFormFieldsPrecheck> actionable =
        _checkBeforePatchFormFields(
      checkBusy: checkBusyTrue,
    );
    if (!actionable.yes) {
      _addErrorLogActionable(
        executionTrace: executionTrace,
        traceStepCodeId: "#112100",
        prefixShortDesc: '_checkBeforePatchFormFields()',
        module: module,
        actionableFalse: actionable,
        showErrSnackBar: true,
        tipDocument: null,
      );
      return FormModelPatchFormFieldsResult(precheck: actionable.errCode);
    }

    final XActivity xActivity =
        _XActivityFormModelPatchFormFields(formModel: this);
    XTask xTask = xActivity.findXTaskByName(task.name)!;
    final executionIntent = xTask.xTaskFormModel!
        ._createAndSetFormModelExecutionIntentPatchFormFields(
            formPatch: formPatch);

    FlutterArtist._rootQueue._addXRootQueueItem(xRootQueueItem: xActivity);
    await FlutterArtist.executor._executeExecutionUnitQueue();
    return executionIntent.result;
  }

  // ***************************************************************************

  @override
  bool _checkBeforeResetForm() => task.checkBeforeResetForm().yes;

  // ***************************************************************************
  // ***************************************************************************

  void __assertThisXTaskFormModel(XTaskFormModel thisXTaskFormModel) {
    if (!identical(thisXTaskFormModel.formModel, this)) {
      throw "Error Assert form model: ${thisXTaskFormModel.formModel} - $this";
    }
  }
}
