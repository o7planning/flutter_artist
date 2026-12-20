part of '../../core.dart';

/// Form model bound to an individual [Stage] within a multi-step [Prozess].
abstract class StageFormModel<
        STAGE_ENUM extends StageEnum,
        INIT_DATA extends StageInitData,
        RESULT_DATA extends StageResultData,
        PROZESS_CONTEXT_DATA extends ProzessContextData,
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
      "STAGE_ENUM": STAGE_ENUM,
      "INIT_DATA": INIT_DATA,
      "RESULT_DATA": RESULT_DATA,
      "PROZESS_CONTEXT_DATA": PROZESS_CONTEXT_DATA,
      "FORM_OUTPUT": FORM_OUTPUT,
      "ADDITIONAL_FORM_RELATED_DATA": ADDITIONAL_FORM_RELATED_DATA,
    };
  }

  @override
  String get name => stage.name;

  late final Stage<
      STAGE_ENUM, //
      INIT_DATA,
      RESULT_DATA,
      PROZESS_CONTEXT_DATA,
      FORM_OUTPUT> stage;

  @override
  Activity get module => stage.module;

  @override
  Prozess<
      STAGE_ENUM, //
      ProzessInitData,
      PROZESS_CONTEXT_DATA> get primaryModel => stage.prozess;

  @override
  Stage get host => stage;

  @override
  Activity get activity => stage.activity;

  @override
  INIT_DATA? get initData => stage.initData;

  @override
  String get pathInfo =>
      "${activity.name} > ${stage.prozess.name} > ${stage.name} > stage-form";

  // ===========================================================================

  StageFormModel({super.config});

  // ===========================================================================

  Type getStageEnumType() => STAGE_ENUM;

  Type getProzessContextDataType() => PROZESS_CONTEXT_DATA;

  // ===========================================================================

  void _bindToStage(
    Stage<
            STAGE_ENUM, //
            INIT_DATA,
            RESULT_DATA,
            PROZESS_CONTEXT_DATA,
            FORM_OUTPUT>
        parentStage,
  ) {
    stage = parentStage;
  }

  XStageFormModel<
      STAGE_ENUM, //
      INIT_DATA,
      RESULT_DATA,
      PROZESS_CONTEXT_DATA,
      FORM_OUTPUT> _createXStageFormModel({
    required FormPatch? formPatch,
  }) {
    return XStageFormModel<
        STAGE_ENUM, //
        INIT_DATA,
        RESULT_DATA,
        PROZESS_CONTEXT_DATA,
        FORM_OUTPUT>._(
      formModel: this,
      formPatch: formPatch,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  @override
  Actionable<StageFormEnablePrecheck> checkFormEnable() {
    return stage.checkFormEnable();
  }

  // ***************************************************************************
  // ***************************************************************************

  @override
  void _refreshControlBars() => stage.ui.refreshControlBars();

  // ===========================================================================
  // EXECUTION INTENT DISPATCHERS & HANDLERS
  // ===========================================================================

  @override
  Future<void> _onChangeFromFormView({
    required Map<String, dynamic> formKeyInstantValuesInUI,
  }) async {
    final XActivity xActivity = _XActivityFormViewChange(formModel: this);
    XStage xStage = xActivity.findXStageByName(stage.name)!;
    xStage.xStageFormModel!._createAndSetFormModelExecutionIntentViewChange(
      formKeyInstantValuesInUI: formKeyInstantValuesInUI,
    );
    FlutterArtist._rootQueue._addXRootQueueItem(xRootQueueItem: xActivity);
    await FlutterArtist.executor._executeExecutionUnitQueue(showOverlay: false);
  }

  @_ExecutionUnitMethodAnnotation()
  @_FormViewChangeAnnotation()
  Future<bool> _unitFormViewChanged({
    required ExecutionTrace executionTrace,
    required ExecutionUnitType executionUnitType,
    required XStageFormModel thisXStageFormModel,
    required FormModelViewChangeIntent executionIntent,
  }) async {
    __assertThisXStageFormModel(thisXStageFormModel);
    thisXStageFormModel._createAndSetFormModelExecutionIntentDone();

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

  @_ExecutionUnitMethodAnnotation()
  @_StageFormModelLoadDataAnnotation()
  Future<bool> _unitLoadFormData({
    required ExecutionTrace executionTrace,
    required ExecutionUnitType executionUnitType,
    required XStageFormModel thisXStageFormModel,
    required FormModelDataLoadIntent executionIntent,
  }) async {
    __assertThisXStageFormModel(thisXStageFormModel);

    thisXStageFormModel._createAndSetFormModelExecutionIntentDone();

    final executionResult = executionIntent.resultWrapper._setResult(
      FormModelDataLoadResult(),
      objectCaller: this,
      methodName: '_unitLoadFormData',
    );

    final visibleX = ui.hasVisibleViews();
    final thisFormDataState = dataState;
    final bool forceReloadForm = switch (thisXStageFormModel.formLoadHint) {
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

    final FormPatch? formPatch = thisXStageFormModel.formPatch;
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

  @_ExecutionUnitMethodAnnotation()
  @_FormModelPatchFormFieldsAnnotation()
  Future<bool> _unitPatchFormFields({
    required ExecutionTrace executionTrace,
    required ExecutionUnitType executionUnitType,
    required XStageFormModel thisXStageFormModel,
    required FormModelPatchFormFieldsIntent executionIntent,
  }) async {
    __assertThisXStageFormModel(thisXStageFormModel);
    thisXStageFormModel._createAndSetFormModelExecutionIntentDone();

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
      codeId: "#110000",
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
        traceStepCodeId: "#110100",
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
    XStage xStage = xActivity.findXStageByName(stage.name)!;
    final executionIntent = xStage.xStageFormModel!
        ._createAndSetFormModelExecutionIntentPatchFormFields(
            formPatch: formPatch);

    FlutterArtist._rootQueue._addXRootQueueItem(xRootQueueItem: xActivity);
    await FlutterArtist.executor._executeExecutionUnitQueue();
    return executionIntent.result;
  }

  // ***************************************************************************

  @override
  bool _checkBeforeResetForm() => stage.checkBeforeResetForm().yes;

  // ***************************************************************************
  // ***************************************************************************

  void __assertThisXStageFormModel(XStageFormModel thisXStageFormModel) {
    if (!identical(thisXStageFormModel.formModel, this)) {
      throw "Error Assert form model: ${thisXStageFormModel.formModel} - $this";
    }
  }
}
