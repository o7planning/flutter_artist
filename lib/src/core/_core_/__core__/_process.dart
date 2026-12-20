part of '../core.dart';

abstract class Prozess<
        STAGE_ENUM extends StageEnum, //
        PROZESS_INIT_DATA extends ProzessInitData,
        PROZESS_CONTEXT_DATA extends ProzessContextData> extends _Core
    implements PrimaryFeatureModel, MnemonicScope, ClassDefViewable {
  @override
  Map<String, Type> getGenericsInfoMap() {
    return {
      "STAGE_ENUM": STAGE_ENUM,
      "PROZESS_INIT_DATA": PROZESS_INIT_DATA,
      "PROZESS_CONTEXT_DATA": PROZESS_CONTEXT_DATA,
    };
  }

  @override
  final String name;

  STAGE_ENUM? _viewingStageEnum;

  STAGE_ENUM? get viewingStageEnum => _viewingStageEnum;

  Stage? get viewingStage =>
      _viewingStageEnum == null ? null : __stageMap[_viewingStageEnum];

  ProzessDataState _dataState = ProzessDataStatePending();

  ProzessDataState get dataState => _dataState;

  PROZESS_CONTEXT_DATA? _prozessContextData;

  PROZESS_CONTEXT_DATA? get prozessContextData => _prozessContextData;

  late final debug = _ProzessDebugInfo(prozess: this);

  final Map<STAGE_ENUM, Stage> __stageMap = {};

  final List<Stage> _orderedStages = [];

  List<Stage> get orderedStages => List.unmodifiable(_orderedStages);

  /// Returns an unmodifiable list of active stages that belong to the executed workflow path
  /// (where [StageRouteStatus] is [StageRouteStatus.active]), sorted by their canonical stage order.
  List<Stage> get orderedActiveStages {
    return List.unmodifiable(
      _orderedStages
          .where((stage) => stage.stageRouteStatus == StageRouteStatus.active),
    );
  }

  List<STAGE_ENUM> get orderedActiveStageEnums {
    return List.unmodifiable(
        orderedActiveStages.map((s) => s.stageId).toList());
  }

  late final Activity activity;

  @override
  Activity get module => activity;

  @override
  Prozess<
      STAGE_ENUM, //
      PROZESS_INIT_DATA,
      PROZESS_CONTEXT_DATA> get primaryModel => this;

  late final ui = _ProzessUiComponents(prozess: this);

  String get title => "Prozess";

  /// Total number of stage enum values defined for this Prozess.
  /// Must be implemented by subclasses to ensure all stage enum members are correctly mapped.
  int get totalStageEnumCount;

  PROZESS_INIT_DATA? _prozessInitData;

  PROZESS_INIT_DATA? get prozessInitData => _prozessInitData;

  bool _isReexecutionAllowed = false;

  // ***************************************************************************
  // *** Constructor ***********************************************************
  // ***************************************************************************

  Prozess({required this.name}) {
    __initializeProzess();
  }

  bool get hasError => _dataState.hasError;

  // ***************************************************************************

  XProzess<STAGE_ENUM, PROZESS_INIT_DATA, PROZESS_CONTEXT_DATA>
      _createXProzess({
    required XActivity xActivity,
  }) {
    return XProzess<STAGE_ENUM, PROZESS_INIT_DATA, PROZESS_CONTEXT_DATA>._(
      prozess: this,
      xActivity: xActivity,
    );
  }

  // ***************************************************************************

  void __initializeProzess() {
    final ProzessStructure<STAGE_ENUM, PROZESS_CONTEXT_DATA> flowStructure =
        defineProzessStructure();

    final stages = flowStructure.stages;

    // ===========================================================================
    // PHASE 1: VALIDATE
    // ===========================================================================

    if (stages.isEmpty) {
      throw AppFatalErrorUtils.___registerError(
        "Prozess '${getClassName(this)}' must have at least one Stage.",
      );
    }

    // Validate the total number of configured stages against totalStageEnumCount.
    final int expectedCount = totalStageEnumCount;
    if (stages.length != expectedCount) {
      throw AppFatalErrorUtils.___registerError(
        "Invalid number of stages in Prozess '${getClassName(this)}': "
        "expected $expectedCount, but found ${stages.length}.",
      );
    }

    final seenStageInstances = <Stage>[];
    final seenFormModelInstances = <StageFormModel>[];
    final stageNames = <String>{};
    final stageIds = <STAGE_ENUM>{};
    final stageOrders = <int>{};
    final stageCodes = <String>{};

    for (final stage in stages) {
      // Guard reused Stage instances (within this Prozess or from another Prozess).
      if (seenStageInstances.any((s) => identical(s, stage)) ||
          __isStageAlreadyBound(stage)) {
        final String existingOwnerInfo = __describeBoundStage(stage);
        throw AppFatalErrorUtils.___registerError(
          "Duplicate or reused Stage instance '${getClassName(stage)}' "
          "(name: '${stage.name}') detected in Prozess '${getClassName(this)}'.\n"
          "This Stage instance is already bound ($existingOwnerInfo).\n"
          "Always instantiate a new Stage directly inside "
          "${getClassName(this)}.defineProzessStructure() and never reuse the same instance.",
        );
      }
      seenStageInstances.add(stage);

      // Validate duplicate Stage names.
      if (!stageNames.add(stage.name)) {
        throw AppFatalErrorUtils.___registerError(
          "Duplicate Stage name '${stage.name}' in Prozess '${getClassName(this)}'.",
        );
      }

      final stageEnum = stage.stageId;

      // Validate duplicate Stage IDs.
      if (!stageIds.add(stageEnum)) {
        throw AppFatalErrorUtils.___registerError(
          "Duplicate Stage Enum '${stage.stageId}' in Prozess '${getClassName(this)}'.",
        );
      }
      // Validate duplicate Stage Orders.
      if (!stageOrders.add(stageEnum.stageOrder)) {
        throw AppFatalErrorUtils.___registerError(
          "Duplicate Stage Order '${stageEnum.stageOrder}' in StageEnum '${getClassName(stageEnum)}'.",
        );
      }
      // Validate duplicate Stage Codes.
      if (!stageCodes.add(stageEnum.stageCode)) {
        throw AppFatalErrorUtils.___registerError(
          "Duplicate Stage Code '${stageEnum.stageCode}' in StageEnum '${getClassName(stageEnum)}'.",
        );
      }

      // Guard StageFormModel instance reuse and generic type compatibility.
      final StageFormModel? formModel = stage.formModel;
      if (formModel != null) {
        if (seenFormModelInstances.any((f) => identical(f, formModel)) ||
            __isStageFormModelAlreadyBound(formModel, stage)) {
          final String existingOwnerInfo =
              __describeBoundStageFormModel(formModel);
          throw AppFatalErrorUtils.___registerError(
            "Duplicate or reused StageFormModel instance '${getClassName(formModel)}' "
            "on Stage '${stage.name}' in Prozess '${getClassName(this)}'.\n"
            "This StageFormModel instance is already bound ($existingOwnerInfo).\n"
            "Always instantiate a new StageFormModel directly inside "
            "${getClassName(this)}.defineProzessStructure() and never reuse the same instance across Stages.",
          );
        }
        seenFormModelInstances.add(formModel);

        final String prozessStageEnumType = getStageEnumType().toString();
        final String formStageEnumType =
            formModel.getStageEnumType().toString();
        if (formStageEnumType != prozessStageEnumType) {
          throw AppFatalErrorUtils.___registerError(
            "StageFormModel '${getClassName(formModel)}' on Stage '${stage.name}' "
            "must have the same STAGE_ENUM type as Prozess '${getClassName(this)}'.\n\n"
            " >> ${getClassName(this)}<STAGE_ENUM> = <$prozessStageEnumType>\n"
            " >> ${getClassName(formModel)}<STAGE_ENUM> = <$formStageEnumType>",
          );
        }

        final String prozessContextType =
            getProzessContextDataType().toString();
        final String formContextType =
            formModel.getProzessContextDataType().toString();
        if (formContextType != prozessContextType) {
          throw AppFatalErrorUtils.___registerError(
            "StageFormModel '${getClassName(formModel)}' on Stage '${stage.name}' "
            "must have the same PROZESS_CONTEXT_DATA type as Prozess '${getClassName(this)}'.\n\n"
            " >> ${getClassName(this)}<PROZESS_CONTEXT_DATA> = <$prozessContextType>\n"
            " >> ${getClassName(formModel)}<PROZESS_CONTEXT_DATA> = <$formContextType>",
          );
        }
      }
    }

    // Validate that initialStageId (if specified) exists in configured stages.
    final STAGE_ENUM? initialStageId = flowStructure.initialStageId;
    if (initialStageId != null && !stageIds.contains(initialStageId)) {
      throw AppFatalErrorUtils.___registerError(
        "Invalid initialStageId '$initialStageId' in Prozess '${getClassName(this)}': "
        "it does not match any Stage configured in defineProzessStructure().",
      );
    }

    // ===========================================================================
    // PHASE 2: SORT
    // ===========================================================================

    final orderedStages = [...stages]..sort((a, b) {
        final aOrder = a.stageId.stageOrder;
        final bOrder = b.stageId.stageOrder;

        return aOrder.compareTo(bOrder);
      });

    // ===========================================================================
    // PHASE 3: REGISTER AND BIND
    // ===========================================================================
    final stageMap = <STAGE_ENUM, Stage>{};
    for (final stage in orderedStages) {
      final stageEnum = stage.stageId;

      stageMap[stageEnum] = stage;
      stage._bindToProzess(this);
    }
    __stageMap
      ..clear()
      ..addAll(stageMap);
    _orderedStages
      ..clear()
      ..addAll(orderedStages);

    // ===========================================================================
    // PHASE 4: INITIALIZE CURRENT STAGE
    // ===========================================================================
    //
    // _viewingStageEnum = orderedStages.first.stageId as STAGE_ENUM;
  }

  // ***************************************************************************
  // INSTANCE REUSE / DOUBLE-BINDING GUARDS
  // ***************************************************************************

  bool __isStageAlreadyBound(Stage stage) {
    if (__stageMap.values.any((s) => identical(s, stage))) {
      return true;
    }
    try {
      stage.prozess;
      return true;
    } on Error {
      return false;
    }
  }

  String __describeBoundStage(Stage stage) {
    try {
      return "prozess: '${stage.prozess.name}', stageName: '${stage.name}'";
    } on Error {
      return "already registered in current Prozess";
    }
  }

  bool __isStageFormModelAlreadyBound(
    StageFormModel formModel,
    Stage expectedOwnerStage,
  ) {
    try {
      return !identical(formModel.stage, expectedOwnerStage);
    } on Error {
      return false;
    }
  }

  String __describeBoundStageFormModel(StageFormModel formModel) {
    try {
      return "stageName: '${formModel.stage.name}'";
    } on Error {
      return "already bound to another Stage";
    }
  }

  void _bindToActivity(Activity parentActivity) {
    late final Activity existingActivity;
    bool isAlreadyBound = false;
    try {
      existingActivity = activity;
      isAlreadyBound = true;
    } on Error {
      isAlreadyBound = false;
    }
    if (isAlreadyBound) {
      throw AppFatalErrorUtils.___registerError(
        "Prozess '${getClassName(this)}' (name: '$name') is already bound to "
        "Activity '${existingActivity.name}' and cannot be bound to '${parentActivity.name}'.",
      );
    }
    activity = parentActivity;
  }

  // ***************************************************************************
  // ***************************************************************************

  Type getStageEnumType() {
    return STAGE_ENUM;
  }

  Type getProzessInitDataType() {
    return PROZESS_INIT_DATA;
  }

  Type getProzessContextDataType() {
    return PROZESS_CONTEXT_DATA;
  }

  // ***************************************************************************
  // ***************************************************************************

  @AbstractMethodAnnotation()
  ProzessStructure<STAGE_ENUM, PROZESS_CONTEXT_DATA> defineProzessStructure();

  @AbstractMethodAnnotation()
  Future<ApiResult<PROZESS_INIT_DATA>> performLoadInitData();

  @AbstractMethodAnnotation()
  STAGE_ENUM? determineNextStage({
    required List<STAGE_ENUM> orderedActiveStageEnums,
    required PROZESS_CONTEXT_DATA sharedContext,
    required PROZESS_INIT_DATA prozessInitData,
  });

  @AbstractMethodAnnotation()
  PROZESS_CONTEXT_DATA createProzessContextData({
    required PROZESS_INIT_DATA prozessInitData,
  });

  @AbstractMethodAnnotation()
  bool isReexecutionAllowed({required PROZESS_INIT_DATA prozessInitData});

  // ***************************************************************************
  // ***************************************************************************

  Stage? findFrontierStage() {
    Stage? lastActiveStage = orderedActiveStages.lastOrNull;
    if (lastActiveStage == null) {
      return null;
    }
    if (!lastActiveStage.dataState.isSubmissionSuccess) {
      return lastActiveStage;
    }
    return null;
  }

  bool _isFrontierStage(Stage stage) {
    Stage? frontierStage = findFrontierStage();
    return identical(frontierStage, stage);
  }

  bool _isViewingStage(Stage stage) {
    return identical(viewingStage, stage);
  }

  bool setViewingStageEnum(STAGE_ENUM stageEnum) {
    Stage stage = findStageByEnum(stageEnum);
    if (stage.isInActiveRoute) {
      _viewingStageEnum = stageEnum;
      return true;
    } else {
      return false;
    }
  }

  Stage findStageByEnum(StageEnum stageEnum) {
    return __stageMap[stageEnum]!;
  }

  Stage? findStageByCode({required String stageCode}) {
    for (Stage stage in _orderedStages) {
      if (stage.stageId.stageCode == stageCode) {
        return stage;
      }
    }
    return null;
  }

  StageEnum? findStageEnumByCode({required String stageCode}) {
    return findStageByCode(stageCode: stageCode)?.stageId;
  }

  // ***************************************************************************
  // ROUTING & NAVIGATION CONTROLS (StageRouteStatus Aware)
  // ***************************************************************************

  @_PrecheckMethod()
  Actionable<ProzessMoveToStagePrecheck> checkBeforeMoveToStage(
    STAGE_ENUM stageId,
  ) {
    return __checkBeforeMoveToStage(
      stageId: stageId,
      checkBusy: true,
    );
  }

  @_PrecheckPrivateMethod()
  Actionable<ProzessMoveToStagePrecheck> __checkBeforeMoveToStage({
    required STAGE_ENUM stageId,
    required bool checkBusy,
  }) {
    final Stage targetStage = findStageByEnum(stageId);
    return ProzessMoveToStagePrecheckUtils.checkBeforeMoveToStage(
      checkBusy: checkBusy,
      isBusy: FlutterArtist.isActionLocked,
      isTargetStageInActiveRoute: targetStage.isInActiveRoute,
    );
  }

  /// Evaluates whether the prozess can navigate to the specified [stageId].
  bool canMoveToStage(STAGE_ENUM stageId) {
    return checkBeforeMoveToStage(stageId).yes;
  }

  /// Navigates the prozess view pointer to the specified active [stageId].
  ///
  /// Flushes any pending text debounce on the current stage before switching.
  /// Returns `true` if successful, or `false` (with an error snackbar and trace log)
  /// if flush or precheck fails.
  Future<bool> moveToStage(STAGE_ENUM stageId) async {
    final bool flushedOk = await _flushCurrentStageBeforeMove(
      isStructurallyAllowed: () =>
          __checkBeforeMoveToStage(stageId: stageId, checkBusy: false).yes,
    );
    if (!flushedOk) {
      return false;
    }

    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "moveToStage",
      parameters: {
        "stageId": stageId,
      },
      isLibMethod: true,
    );

    final Actionable<ProzessMoveToStagePrecheck> actionable =
        checkBeforeMoveToStage(stageId);

    if (!actionable.yes) {
      _addErrorLogActionable(
        executionTrace: executionTrace,
        traceStepCodeId: "#131300",
        prefixShortDesc: 'checkBeforeMoveToStage()',
        module: module,
        actionableFalse: actionable,
        showErrSnackBar: true,
        tipDocument: null,
      );
      return false;
    }

    _viewingStageEnum = stageId;
    _refreshProzessAfterChangeViewingStage();
    return true;
  }

  @_PrecheckMethod()
  Actionable<ShowProzessContextDataInspectorPrecheck>
      checkBeforeShowContextDataInspector() {
    return ShowProzessContextDataInspectorPrecheckUtils
        .checkBeforeShowContextDataInspector(
      hasContextData: _prozessContextData != null,
      loggedInUser: FlutterArtist.loggedInUser,
    );
  }

  /// Checks whether the form of the currently viewing stage can be reset.
  @_PrecheckMethod()
  Actionable<StageFormResetPrecheck> checkBeforeViewingStageFormReset({
    bool checkAllow = true,
  }) {
    final Stage? currentStage = viewingStage;
    if (currentStage == null) {
      return Actionable.no(
        errCode: StageFormResetPrecheck.noViewingStage,
      );
    }
    return currentStage.checkBeforeResetForm(checkAllow: checkAllow);
  }

  @_PrecheckMethod()
  Actionable<ShowStageResultDataInspectorPrecheck>
      checkBeforeShowViewingStageResultDataInspector() {
    final Stage? currentStage = viewingStage;
    if (currentStage == null) {
      return Actionable.no(
        errCode: ShowStageResultDataInspectorPrecheck.noViewingStage,
      );
    }
    return currentStage.checkBeforeShowResultDataInspector();
  }

  @_PrecheckMethod()
  Actionable<ShowStageInitDataInspectorPrecheck>
      checkBeforeShowViewingStageInitDataInspector() {
    final Stage? currentStage = viewingStage;
    if (currentStage == null) {
      return Actionable.no(
        errCode: ShowStageInitDataInspectorPrecheck.noViewingStage,
      );
    }
    return currentStage.checkBeforeShowInitDataInspector();
  }

  void cancel() {
    // TODO
  }

  @_RootMethodAnnotation()
  Future<Actionable<ShowStageInitDataInspectorPrecheck>>
      showDebugViewingStageInitDataInspector({
    bool showErrorSnackBar = true,
  }) async {
    final actionable = checkBeforeShowViewingStageInitDataInspector();
    if (!actionable.yes) {
      if (showErrorSnackBar) {
        final ShowStageInitDataInspectorPrecheck err = actionable.errCode!;
        this.showErrorSnackBar(
          message: err.message,
          errorDetails: err.details,
        );
      }
      return actionable;
    }
    return await viewingStage!.showDebugInitDataInspector(
      showErrorSnackBar: showErrorSnackBar,
    );
  }

  @_RootMethodAnnotation()
  Future<Actionable<ShowStageResultDataInspectorPrecheck>>
      showDebugViewingStageResultDataInspector({
    bool showErrorSnackBar = true,
  }) async {
    final actionable = checkBeforeShowViewingStageResultDataInspector();
    if (!actionable.yes) {
      if (showErrorSnackBar) {
        final ShowStageResultDataInspectorPrecheck err = actionable.errCode!;
        this.showErrorSnackBar(
          message: err.message,
          errorDetails: err.details,
        );
      }
      return actionable;
    }
    return await viewingStage!.showDebugResultDataInspector(
      showErrorSnackBar: showErrorSnackBar,
    );
  }

  /// Resets the form of the currently viewing stage to its initial state.
  @_RootMethodAnnotation()
  void resetViewingStageForm() {
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "resetViewingStageForm",
      parameters: null,
      isLibMethod: true,
    );

    final Actionable<StageFormResetPrecheck> actionable =
        checkBeforeViewingStageFormReset();

    if (!actionable.yes) {
      _addErrorLogActionable(
        executionTrace: executionTrace,
        traceStepCodeId: "#128100",
        prefixShortDesc: 'checkBeforeViewingStageFormReset()',
        module: module,
        actionableFalse: actionable,
        showErrSnackBar: true,
        tipDocument: null,
      );
      return;
    }

    viewingStage!.formModel!.resetForm();
  }

  // ===========================================================================
  // NEXT & PREVIOUS STAGE NAVIGATION CONTROLS
  // ===========================================================================

  /// Flushes any pending 350ms text debounce on the currently viewing stage's
  /// form before disposing it during a stage switch.
  Future<bool> _flushCurrentStageBeforeMove({
    required bool Function() isStructurallyAllowed,
  }) async {
    if (FlutterArtist.executor.isBusy ||
        FlutterArtist.isFieldChangeCycleActive) {
      return true;
    }
    final BaseFormModel? currentForm = viewingStage?.formModel;
    if (currentForm == null || !currentForm._hasPendingTextDebounce) {
      return true;
    }
    if (!isStructurallyAllowed()) {
      return true;
    }
    return await currentForm._flushPendingTextFieldNow(sealCutout: true);
  }

  @_PrecheckMethod()
  Actionable<ProzessMoveToNextStagePrecheck> checkBeforeMoveToNextStage() {
    return __checkBeforeMoveToNextStage(checkBusy: true);
  }

  @_PrecheckPrivateMethod()
  Actionable<ProzessMoveToNextStagePrecheck> __checkBeforeMoveToNextStage({
    required bool checkBusy,
  }) {
    final Stage? currentStage = viewingStage;
    final List<Stage> activeStages = orderedActiveStages;
    final int currentIndex =
        currentStage == null ? -1 : activeStages.indexOf(currentStage);

    return ProzessMoveToNextStagePrecheckUtils.checkBeforeMoveToNextStage(
      checkBusy: checkBusy,
      isBusy: FlutterArtist.isActionLocked,
      hasViewingStage: _viewingStageEnum != null && currentStage != null,
      currentIndex: currentIndex,
      activeStagesCount: activeStages.length,
    );
  }

  @_PrecheckMethod()
  Actionable<ProzessMoveToPreviousStagePrecheck>
      checkBeforeMoveToPreviousStage() {
    return __checkBeforeMoveToPreviousStage(checkBusy: true);
  }

  @_PrecheckPrivateMethod()
  Actionable<ProzessMoveToPreviousStagePrecheck>
      __checkBeforeMoveToPreviousStage({
    required bool checkBusy,
  }) {
    final Stage? currentStage = viewingStage;
    final List<Stage> activeStages = orderedActiveStages;
    final int currentIndex =
        currentStage == null ? -1 : activeStages.indexOf(currentStage);

    return ProzessMoveToPreviousStagePrecheckUtils
        .checkBeforeMoveToPreviousStage(
      checkBusy: checkBusy,
      isBusy: FlutterArtist.isActionLocked,
      hasViewingStage: _viewingStageEnum != null && currentStage != null,
      currentIndex: currentIndex,
    );
  }

  /// Evaluates whether the prozess can move forward to the next active stage in [orderedActiveStages].
  bool canMoveToNextStage() {
    return checkBeforeMoveToNextStage().yes;
  }

  /// Evaluates whether the prozess can move backward to the previous active stage in [orderedActiveStages].
  bool canMoveToPreviousStage() {
    return checkBeforeMoveToPreviousStage().yes;
  }

  /// Moves the viewing stage pointer forward to the next active stage in [orderedActiveStages].
  ///
  /// Flushes any pending text debounce on the current stage before switching.
  /// Returns `true` if successful, or `false` (with an error snackbar) if flush or precheck fails.
  Future<bool> moveToNextStage() async {
    final bool flushedOk = await _flushCurrentStageBeforeMove(
      isStructurallyAllowed: () =>
          __checkBeforeMoveToNextStage(checkBusy: false).yes,
    );
    if (!flushedOk) {
      return false;
    }

    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "moveToNextStage",
      parameters: null,
      isLibMethod: true,
    );

    final Actionable<ProzessMoveToNextStagePrecheck> actionable =
        checkBeforeMoveToNextStage();

    if (!actionable.yes) {
      _addErrorLogActionable(
        executionTrace: executionTrace,
        traceStepCodeId: "#127100",
        prefixShortDesc: 'checkBeforeMoveToNextStage()',
        module: module,
        actionableFalse: actionable,
        showErrSnackBar: true,
        tipDocument: null,
      );
      return false;
    }

    final List<Stage> activeStages = orderedActiveStages;
    final int currentIndex = activeStages.indexOf(viewingStage!);
    final Stage nextActiveStage = activeStages[currentIndex + 1];
    _viewingStageEnum = nextActiveStage.stageId as STAGE_ENUM;

    // Refresh UI to display the next active stage view and form.
    _refreshProzessAfterChangeViewingStage();
    return true;
  }

  /// Moves the viewing stage pointer backward to the previous active stage in [orderedActiveStages].
  ///
  /// Flushes any pending text debounce on the current stage before switching.
  /// Returns `true` if successful, or `false` (with an error snackbar) if flush or precheck fails.
  Future<bool> moveToPreviousStage() async {
    final bool flushedOk = await _flushCurrentStageBeforeMove(
      isStructurallyAllowed: () =>
          __checkBeforeMoveToPreviousStage(checkBusy: false).yes,
    );
    if (!flushedOk) {
      return false;
    }

    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "moveToPreviousStage",
      parameters: null,
      isLibMethod: true,
    );

    final Actionable<ProzessMoveToPreviousStagePrecheck> actionable =
        checkBeforeMoveToPreviousStage();

    if (!actionable.yes) {
      _addErrorLogActionable(
        executionTrace: executionTrace,
        traceStepCodeId: "#132200",
        prefixShortDesc: 'checkBeforeMoveToPreviousStage()',
        module: module,
        actionableFalse: actionable,
        showErrSnackBar: true,
        tipDocument: null,
      );
      return false;
    }

    final List<Stage> activeStages = orderedActiveStages;
    final int currentIndex = activeStages.indexOf(viewingStage!);
    final Stage prevActiveStage = activeStages[currentIndex - 1];
    _viewingStageEnum = prevActiveStage.stageId as STAGE_ENUM;

    // Refresh UI to display the previous active stage view and form.
    _refreshProzessAfterChangeViewingStage();
    return true;
  }

  // ***************************************************************************
  // ***************************************************************************

  Future<bool> _showConfirmRestartStageDialog() async {
    return await ProzessRestartConfirmDialog.show(
      context: FlutterArtistCore.context,
      prozess: this,
      targetStage: viewingStage,
      mode: _RestartConfirmMode.stage,
    );
  }

  Future<bool> _showConfirmRestartProzessDialog() async {
    return await ProzessRestartConfirmDialog.show(
      context: FlutterArtistCore.context,
      prozess: this,
      targetStage: null,
      mode: _RestartConfirmMode.process,
    );
  }

  // ===========================================================================
  // RESTART PROZESS
  // ===========================================================================

  /// Restarts the entire Prozess from the beginning.
  Future<
      ProzessRestartResult<STAGE_ENUM, PROZESS_INIT_DATA,
          PROZESS_CONTEXT_DATA>> restart({bool askConfirm = true}) async {
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "restart",
      parameters: {"askConfirm": askConfirm},
      isLibMethod: true,
    );

    // 1. Precheck
    final Actionable<ProzessRestartPrecheck> actionable = checkBeforeRestart();

    if (!actionable.yes) {
      _addErrorLogActionable(
        executionTrace: executionTrace,
        traceStepCodeId: "#115200",
        prefixShortDesc: 'checkBeforeRestart()',
        module: module,
        actionableFalse: actionable,
        showErrSnackBar: true,
        tipDocument: null,
      );
      return ProzessRestartResult(precheck: actionable.errCode!);
    }

    // 2. Confirm Dialog
    if (askConfirm) {
      bool confirm = await _showConfirmRestartProzessDialog();
      if (!confirm) {
        return ProzessRestartResult(precheck: ProzessRestartPrecheck.cancelled);
      }
    }
    final XActivity xActivity = _XActivityProzessStart(prozess: this);
    final thisXProzess = xActivity.findXProzessByName(name) as XProzess<
        STAGE_ENUM, //
        PROZESS_INIT_DATA,
        PROZESS_CONTEXT_DATA>;
    final ProzessRestartIntent<
            STAGE_ENUM, //
            PROZESS_INIT_DATA,
            PROZESS_CONTEXT_DATA> executionIntent =
        thisXProzess._createAndSetProzessIntentRestart();

    FlutterArtist._rootQueue._addXRootQueueItem(xRootQueueItem: xActivity);
    await FlutterArtist.executor._executeExecutionUnitQueue();
    return executionIntent.result;
  }

  // ===========================================================================
  // RESTART VIEWING STAGE
  // ===========================================================================

  /// Restarts the currently viewing stage.
  /// Asks for user confirmation before proceeding.
  Future<StageRestartResult> restartViewingStage({
    bool askConfirm = true,
  }) async {
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "restartViewingStage",
      parameters: {"askConfirm": askConfirm},
      isLibMethod: true,
    );

    // 1. Precheck
    final Actionable<StageRestartPrecheck> actionable =
        checkBeforeViewingStageRestart();

    if (!actionable.yes) {
      _addErrorLogActionable(
        executionTrace: executionTrace,
        traceStepCodeId: "#126100",
        prefixShortDesc: 'checkBeforeViewingStageRestart()',
        module: module,
        actionableFalse: actionable,
        showErrSnackBar: true,
        tipDocument: null,
      );
      return StageRestartResult(precheck: actionable.errCode!);
    }

    // 2. Confirm Dialog
    if (askConfirm) {
      bool confirm = await _showConfirmRestartStageDialog();
      if (!confirm) {
        return StageRestartResult(
          precheck: StageRestartPrecheck.cancelled,
        );
      }
    }

    // 3. Reset Stage State
    _resetProzessAndStageStateInternal(viewingStage!);

    // 4. Load Stage Init Data
    return await viewingStage!._restartAfterPrecheckSuccessful();
  }

  void _resetProzessAndStageStateInternal(Stage stage) {
    _dataState = ProzessDataStateTransitionSuccess();
    stage._dataState = const StageDataStatePending();

    if (stage.formModel != null) {
      stage.formModel!._clearDataWithDataState(
        formDataState: const FormDataStatePending(),
      );
    }

    bool pastTargetStage = false;
    for (var s in _orderedStages) {
      if (s.stageId == stage.stageId) {
        pastTargetStage = true;
        continue;
      }
      if (pastTargetStage) {
        s._dataState = const StageDataStateNone();
        s._stageRouteStatus = StageRouteStatus.unreached;
        s.formModel?._clearDataWithDataState(
          formDataState: const FormDataStateNone(),
        );
      }
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  Future<StageSubmitResult> submitViewingStage() async {
    final BaseFormModel? currentForm = viewingStage?.formModel;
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
          final StageSubmitResult failResult =
              StageSubmitResult(precheck: null);
          failResult._setErrorInfo(errorInfo: flushErrorInfo);
          return failResult;
        }
      }
    }

    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "submitViewingStage",
      parameters: {},
      isLibMethod: true,
    );
    //
    executionTrace.addNonControllableCall(
      codeId: "#122000",
      caller: this,
      methodName: "checkBeforeViewingStageSubmit",
      suffixShortDesc: "",
    );
    Actionable<StageSubmitPrecheck> actionable =
        checkBeforeViewingStageSubmit();

    if (!actionable.yes) {
      if (actionable.errCode == StageSubmitPrecheck.formInvalidated) {
        viewingStage?.formModel?.ui.focusFirstErrorField();
      }
      _addErrorLogActionable(
        executionTrace: executionTrace,
        traceStepCodeId: "#122100",
        prefixShortDesc: 'checkBeforeViewingStageSubmit()',
        module: module,
        actionableFalse: actionable,
        showErrSnackBar: true,
        tipDocument: null,
      );
      return StageSubmitResult(precheck: actionable.errCode);
    }
    return await viewingStage!._submitAfterPrecheckSuccessful();
  }

  // ***************************************************************************
  // ***************************************************************************

  @_RootMethodAnnotation()
  Future<Actionable<ShowProzessContextDataInspectorPrecheck>>
      showDebugContextDataInspector({
    bool showErrorSnackBar = true,
  }) async {
    final Actionable<ShowProzessContextDataInspectorPrecheck> actionable =
        checkBeforeShowContextDataInspector();

    if (!actionable.yes) {
      if (showErrorSnackBar) {
        final ShowProzessContextDataInspectorPrecheck err = actionable.errCode!;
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
      targetObject: prozessContextData!,
    );
    return actionable;
  }

  @_PrecheckMethod()
  Actionable<ShowProzessInitDataInspectorPrecheck>
      checkBeforeShowInitDataInspector() {
    return ShowProzessInitDataInspectorPrecheckUtils
        .checkBeforeShowInitDataInspector(
      hasInitData: _prozessInitData != null,
      loggedInUser: FlutterArtist.loggedInUser,
    );
  }

  @_RootMethodAnnotation()
  Future<Actionable<ShowProzessInitDataInspectorPrecheck>>
      showDebugInitDataInspector({
    bool showErrorSnackBar = true,
  }) async {
    final Actionable<ShowProzessInitDataInspectorPrecheck> actionable =
        checkBeforeShowInitDataInspector();

    if (!actionable.yes) {
      if (showErrorSnackBar) {
        final ShowProzessInitDataInspectorPrecheck err = actionable.errCode!;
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
      targetObject: prozessInitData!,
    );
    return actionable;
  }

  void _broadcastProzessHidden() {
    // TODO...
  }

  // ***************************************************************************
  // ***************************************************************************

  @_PrecheckMethod()
  Actionable<ShowFormModelInspectorPrecheck>
      checkBeforeShowViewingStageFormModelInspector() {
    BaseFormModel? formModel = viewingStage?.formModel;
    if (formModel == null) {
      return Actionable.no(
        errCode: ShowFormModelInspectorPrecheck.noForm,
      );
    }
    return formModel.checkBeforeShowFormModelInspector();
  }

  @_RootMethodAnnotation()
  Future<Actionable<ShowFormModelInspectorPrecheck>>
      showDebugViewingStageFormInspector({
    bool showErrorSnackBar = true,
  }) async {
    final actionable = checkBeforeShowViewingStageFormModelInspector();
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
    BaseFormModel? formModel = viewingStage?.formModel;
    return await formModel!.showDebugFormModelInspector(
      locationInfo: getClassNameWithoutGenerics(this),
      showErrorSnackBar: showErrorSnackBar,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  @_PrecheckMethod()
  Actionable<StageRewindPrecheck> checkBeforeRewindFrontierToStage(
    STAGE_ENUM targetStageEnum,
  ) {
    final Stage targetStage = findStageByEnum(targetStageEnum);

    return StageRewindPrecheckUtils.checkBeforeRewindFrontierToStage(
      checkBusy: true,
      isBusy: FlutterArtist.isActionLocked,
      targetStageOrder: targetStage.stageId.stageOrder,
      hasTargetStage: true,
      targetStageIsSubmitted: targetStage.isSubmitted,
      reexecutionAllowed: _isReexecutionAllowed,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  @_PrecheckMethod()
  Actionable<StageRestartPrecheck> checkBeforeViewingStageRestart() {
    return __checkBeforeViewingStageRestart(
      checkBusy: true,
      targetStage: viewingStage,
    );
  }

  Actionable<StageRestartPrecheck> __checkBeforeViewingStageRestart({
    required bool checkBusy,
    required Stage? targetStage,
  }) {
    return StageRestartPrecheckUtils.checkBeforeRestartStage(
      checkBusy: checkBusy,
      isBusy: FlutterArtist.isActionLocked,
      targetStage: targetStage,
      isRestartAllowed: true,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  @_PrecheckMethod()
  Actionable<ProzessRestartPrecheck> checkBeforeRestart() {
    return _checkBeforeRestart(
      checkBusy: true,
    );
  }

  Actionable<ProzessRestartPrecheck> _checkBeforeRestart({
    required bool checkBusy,
  }) {
    return ProzessRestartPrecheckUtils.checkBeforeRestart(
      checkBusy: checkBusy,
      isBusy: FlutterArtist.isActionLocked,
    );
  }

  @_PrecheckMethod()
  Actionable<StageSubmitPrecheck> checkBeforeViewingStageSubmit({
    bool checkValidate = true,
  }) {
    return __checkBeforeSubmitStage(
      checkBusy: true,
      checkTargetFormValidate: checkValidate,
      targetStage: viewingStage,
    );
  }

  // ***************************************************************************

  @_PrecheckPrivateMethod()
  Actionable<StageSubmitPrecheck> __checkBeforeSubmitStage({
    required bool checkBusy,
    required bool checkTargetFormValidate,
    required Stage? targetStage,
  }) {
    final int? targetStageOrder = targetStage?.stageId.stageOrder;
    final int? viewingStageOrder = viewingStage?.stageId.stageOrder;

    final bool hasTargetForm = targetStage?.formModel != null;
    final StageDataState targetStageDataState =
        targetStage?.dataState ?? StageDataStateNone();

    final FormDataState targetFormDataState =
        targetStage?.formModel?.dataState ?? FormDataStateNone();

    return StageSubmitPrecheckUtils.checkBeforeSubmit(
      checkBusy: checkBusy,
      isBusy: FlutterArtist.isActionLocked,
      targetStageOrder: targetStageOrder,
      viewingStageOrder: viewingStageOrder,
      checkTargetFormValidate: checkTargetFormValidate,
      targetStageDataState: targetStageDataState,
      hasTargetForm: hasTargetForm,
      targetFormDataState: targetFormDataState,
      getActiveFormStates: targetStage?.formModel != null
          ? () => targetStage!.formModel!.ui._visibleFormBuilderStates
          : null,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  Future<void> _unitRestartProzess({
    required ExecutionTrace executionTrace,
    required ExecutionUnitType executionUnitType,
    required XProzess thisXProzess,
    required ProzessRestartIntent<STAGE_ENUM, PROZESS_INIT_DATA,
            PROZESS_CONTEXT_DATA>
        executionIntent,
  }) async {
    __assertThisXProzess(thisXProzess);

    thisXProzess._createAndSetProzessIntentDone(
      lastIntentInfo: "Load Init Data",
    );

    final executionResult = executionIntent.resultWrapper._setResult(
      ProzessRestartResult<
          STAGE_ENUM, //
          PROZESS_INIT_DATA,
          PROZESS_CONTEXT_DATA>(
        precheck: null,
      ),
      objectCaller: this,
      methodName: '_unitRestartProzess',
    );
    ProzessErrorInfo? prozessErrorInfo;
    try {
      executionTrace.addNonControllableCall(
        codeId: "#116040",
        caller: this,
        methodName: '_resetProzessStateInternal',
        suffixShortDesc: '',
      );
      _resetProzessStateInternal();
    } catch (e, stackTrace) {
      prozessErrorInfo = ProzessErrorInfo(
        prozessErrorMethod: ProzessErrorMethod.resetProzessStateInternal,
        error: e,
        errorStackTrace: stackTrace,
      );

      final ErrorInfo errorInfo = _handleError(
        module: module,
        methodName: "_resetProzessStateInternal",
        error: e,
        stackTrace: stackTrace,
        showSnackBar: true,
        tipDocument: null,
      );
      executionResult._setErrorInfo(errorInfo: errorInfo);
      // Pending or LoadedStale.
      _dataState = ProzessDataStateUtils.calculateDataStateOnLoadInitDataError(
        currentDataState: _dataState,
        errorInfo: prozessErrorInfo,
        hasExistingInitData: _prozessInitData != null,
      );
      return;
    }
    PROZESS_INIT_DATA? prozessInitData;
    try {
      executionTrace.addControllableCall(
        codeId: "#116600",
        caller: this,
        methodName: 'performLoadInitData',
        suffixShortDesc: '',
      );
      debug._performLoadInitDataCount++;

      ApiResult<PROZESS_INIT_DATA> result = await performLoadInitData();
      result.throwIfError();
      prozessInitData = result.data;

      if (prozessInitData == null) {
        if (PROZESS_INIT_DATA == EmptyProzessInitData) {
          prozessInitData = EmptyProzessInitData() as PROZESS_INIT_DATA;
        }
      }
      if (prozessInitData == null) {
        throw AppError(
          errorMessage:
              "${getClassName(this)}.performLoadInitData() return null InitData",
        );
      }
    } catch (e, stackTrace) {
      prozessErrorInfo = ProzessErrorInfo(
        prozessErrorMethod: ProzessErrorMethod.performLoadInitData,
        error: e,
        errorStackTrace: stackTrace,
      );

      final ErrorInfo errorInfo = _handleError(
        module: module,
        methodName: "performLoadInitData",
        error: e,
        stackTrace: stackTrace,
        showSnackBar: true,
        tipDocument: null,
      );
      executionResult._setErrorInfo(errorInfo: errorInfo);
      // Pending or LoadedStale.
      _dataState = ProzessDataStateUtils.calculateDataStateOnLoadInitDataError(
        currentDataState: _dataState,
        errorInfo: prozessErrorInfo,
        hasExistingInitData: _prozessInitData != null,
      );
      return;
    }
    //
    // Now `prozessInitData` is not null.
    //
    try {
      executionTrace.addControllableCall(
        codeId: "#116700",
        caller: this,
        methodName: 'isReexecutionAllowed',
        suffixShortDesc: '',
      );
      _isReexecutionAllowed = isReexecutionAllowed(
        prozessInitData: prozessInitData,
      );
    } catch (e, stackTrace) {
      _isReexecutionAllowed = false;

      prozessErrorInfo = ProzessErrorInfo(
        prozessErrorMethod: ProzessErrorMethod.isReexecutionAllowed,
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
      // Pending or LoadedStale.
      _dataState = ProzessDataStateUtils.calculateDataStateOnLoadInitDataError(
        currentDataState: _dataState,
        errorInfo: prozessErrorInfo,
        hasExistingInitData: _prozessInitData != null,
      );
      return;
    }
    // Create createProzessContextData()
    try {
      executionTrace.addControllableCall(
        codeId: "#116800",
        caller: this,
        methodName: 'createProzessContextData',
        suffixShortDesc: '',
      );
      _prozessContextData = createProzessContextData(
        prozessInitData: prozessInitData,
      );
    } catch (e, stackTrace) {
      prozessErrorInfo = ProzessErrorInfo(
        prozessErrorMethod: ProzessErrorMethod.createProzessContextData,
        error: e,
        errorStackTrace: stackTrace,
      );

      final ErrorInfo errorInfo = _handleError(
        module: module,
        methodName: "createProzessContextData",
        error: e,
        stackTrace: stackTrace,
        showSnackBar: true,
        tipDocument: null,
      );

      executionResult._setErrorInfo(errorInfo: errorInfo);
      // Pending or LoadedStale.
      _dataState = ProzessDataStateUtils.calculateDataStateOnLoadInitDataError(
        currentDataState: _dataState,
        errorInfo: prozessErrorInfo,
        hasExistingInitData: _prozessInitData != null,
      );
      return;
    }
    _prozessInitData = prozessInitData;
    _dataState = ProzessDataStateLoadedFresh();

    executionTrace.addInfo(
      codeId: "#116900",
      shortDesc: 'Create ${debugObjHtml(ProzessDetermineNextStageIntent)}.',
    );
    thisXProzess._createAndSetProzessIntentDetermineNextStage(
      prozessInitData: prozessInitData,
    );
  }

  // ***************************************************************************

  void _resetProzessStateInternal() {
    _dataState = ProzessDataStatePending();
    _prozessInitData = null;
    _prozessContextData?.reset();
    _viewingStageEnum = null;

    for (var stage in _orderedStages) {
      stage._resetStageStateInternal();
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  Future<void> _unitDetermineNextStage({
    required ExecutionTrace executionTrace,
    required ExecutionUnitType executionUnitType,
    required XProzess thisXProzess,
    required ProzessDetermineNextStageIntent<
            STAGE_ENUM, //
            PROZESS_INIT_DATA,
            PROZESS_CONTEXT_DATA>
        executionIntent,
  }) async {
    __assertThisXProzess(thisXProzess);

    thisXProzess._createAndSetProzessIntentDone(
      lastIntentInfo: "Determine Next Stage",
    );

    final executionResult = executionIntent.resultWrapper._setResult(
      ProzessDetermineNextStageResult<STAGE_ENUM, PROZESS_INIT_DATA,
          PROZESS_CONTEXT_DATA>(precheck: null),
      objectCaller: this,
      methodName: '_unitDetermineNextStage',
    );
    //
    // IMPORTANT: Guaranteed to be non-null.
    //
    final PROZESS_INIT_DATA prozessInitData = _prozessInitData!;
    final PROZESS_CONTEXT_DATA prozessContextData = _prozessContextData!;
    // Reset ProzessContextData:
    try {
      executionTrace.addControllableCall(
        codeId: "#124100",
        caller: prozessContextData,
        methodName: 'reset',
        suffixShortDesc: "",
      );
      prozessContextData.reset();
    } catch (e, stackTrace) {
      ProzessErrorInfo prozessErrorInfo = ProzessErrorInfo(
        prozessErrorMethod: ProzessErrorMethod.contextDataReset,
        error: e,
        errorStackTrace: stackTrace,
      );
      final ErrorInfo errorInfo = _handleError(
        module: module,
        methodName: "reset",
        error: e,
        stackTrace: stackTrace,
        showSnackBar: true,
        tipDocument: null,
      );
      executionResult._setErrorInfo(errorInfo: errorInfo);
      _dataState =
          ProzessDataStateUtils.calculateDataStateOnDetermineNextStageError(
        currentDataState: _dataState,
        errorInfo: prozessErrorInfo,
      );
      return;
    }
    try {
      executionTrace.addInfo(
        codeId: "#124200",
        shortDesc: "Debug",
        parameters: {
          "orderedActiveStages": orderedActiveStages,
        },
      );
      executionTrace.addNonControllableCall(
        codeId: "#124400",
        caller: prozessContextData,
        methodName: '_updateFromActiveStages',
        suffixShortDesc:
            "This method will call ${debugObjHtml(prozessContextData)}.updateFromActiveStage() method.",
        parameters: {
          "orderedActiveStages": orderedActiveStages,
        },
      );
      prozessContextData._updateFromActiveStages(orderedActiveStages);
    } catch (e, stackTrace) {
      ProzessErrorInfo prozessErrorInfo = ProzessErrorInfo(
        prozessErrorMethod: ProzessErrorMethod.contextDataUpdateFromActiveStage,
        error: e,
        errorStackTrace: stackTrace,
      );
      final ErrorInfo errorInfo = _handleError(
        module: module,
        methodName: "updateFromActiveStage",
        error: e,
        stackTrace: stackTrace,
        showSnackBar: true,
        tipDocument: null,
      );
      executionResult._setErrorInfo(errorInfo: errorInfo);
      _dataState =
          ProzessDataStateUtils.calculateDataStateOnDetermineNextStageError(
        currentDataState: _dataState,
        errorInfo: prozessErrorInfo,
      );
      return;
    }
    //
    STAGE_ENUM? determinedNextStageEnum;
    try {
      final Stage? currentFrontierStage = findFrontierStage();
      final STAGE_ENUM? currentFrontierStageEnum =
          currentFrontierStage?.stageId as STAGE_ENUM?;

      executionTrace.addInfo(
        codeId: "#124600",
        shortDesc: "Before call determineNextStage().",
        parameters: {
          "currentFrontierStageEnum": currentFrontierStageEnum,
          "viewingStageEnum": _viewingStageEnum,
          "orderedActiveStageEnums": orderedActiveStageEnums,
        },
      );
      determinedNextStageEnum = determineNextStage(
        orderedActiveStageEnums: orderedActiveStageEnums,
        sharedContext: prozessContextData,
        prozessInitData: prozessInitData,
      );
      executionTrace.addInfo(
        codeId: "#124700",
        shortDesc: "After call determineNextStage().",
        parameters: {
          "determinedNextStageEnum": determinedNextStageEnum,
        },
      );
      CheckNextStageUtils.checkDeterminedNextStage(
        viewingStageEnum: _viewingStageEnum,
        determinedNextStageEnum: determinedNextStageEnum,
      );
      _dataState = ProzessDataStateTransitionSuccess();
    } catch (e, stackTrace) {
      ProzessErrorInfo prozessErrorInfo = ProzessErrorInfo(
        prozessErrorMethod: ProzessErrorMethod.determineInitialStage,
        error: e,
        errorStackTrace: stackTrace,
      );
      final ErrorInfo errorInfo = _handleError(
        module: module,
        methodName: "determineNextStage",
        error: e,
        stackTrace: stackTrace,
        showSnackBar: true,
        tipDocument: null,
      );
      executionResult._setErrorInfo(errorInfo: errorInfo);
      _dataState =
          ProzessDataStateUtils.calculateDataStateOnDetermineNextStageError(
        currentDataState: _dataState,
        errorInfo: prozessErrorInfo,
      );
      return;
    }
    //
    // determinedNextStageEnum == null (No more stages -> Workflow finished)
    //
    if (determinedNextStageEnum == null) {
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
          final ProzessErrorInfo prozessErrorInfo = ProzessErrorInfo(
            prozessErrorMethod: ProzessErrorMethod.determineInitialStage,
            error: e,
            errorStackTrace: stackTrace,
          );
          final ErrorInfo errorInfo = _handleError(
            module: module,
            methodName: "establishSession",
            error: e,
            stackTrace: stackTrace,
            showSnackBar: true,
            tipDocument: null,
          );
          executionResult._setErrorInfo(errorInfo: errorInfo);
          _dataState =
              ProzessDataStateUtils.calculateDataStateOnDetermineNextStageError(
            currentDataState: _dataState,
            errorInfo: prozessErrorInfo,
          );
          return;
        }
      }

      // Transition to completed only after onProzessCompleted() succeeds.
      final ErrorInfo? completionError = await __onProzessCompletedInternal();
      if (completionError != null) {
        executionResult._setErrorInfo(errorInfo: completionError);
      }
    }
    // determinedNextStageEnum != null
    else {
      final Stage determinedNextStage =
          findStageByEnum(determinedNextStageEnum);
      executionTrace.addInfo(
        codeId: "#124840",
        shortDesc: "Add ${debugObjHtml(determinedNextStage)} to Active Route.",
      );
      determinedNextStage._setStageRouteStatusToActive();

      for (Stage stage in _orderedStages) {
        if (stage._stageRouteStatus != StageRouteStatus.active &&
            stage.stageId.stageOrder < determinedNextStage.stageId.stageOrder) {
          executionTrace.addInfo(
            codeId: "#124860",
            shortDesc:
                "Set ${debugObjHtml(stage)}.stageRouteStatus to Bypassed.",
          );
          stage._setStageRouteStatusToBypassed();
        }
      }
      determinedNextStage._dataState = StageDataStatePending();
      _viewingStageEnum = determinedNextStageEnum;
      executionTrace.addInfo(
        codeId: "#124900",
        shortDesc: "Debug.",
        parameters: {
          "viewingStageEnum": _viewingStageEnum,
          "orderedActiveStageEnums": orderedActiveStageEnums,
        },
      );
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  Future<ErrorInfo?> __onProzessCompletedInternal() async {
    try {
      await onProzessCompleted();
      _dataState = const ProzessDataStateCompleted();
      return null;
    } catch (e, stackTrace) {
      final ProzessErrorInfo prozessErrorInfo = ProzessErrorInfo(
        prozessErrorMethod: ProzessErrorMethod.onProzessCompleted,
        error: e,
        errorStackTrace: stackTrace,
      );
      final ErrorInfo errorInfo = _handleError(
        module: module,
        methodName: "onProzessCompleted",
        error: e,
        stackTrace: stackTrace,
        showSnackBar: true,
        tipDocument: null,
      );
      _dataState =
          ProzessDataStateUtils.calculateDataStateOnDetermineNextStageError(
        currentDataState: _dataState,
        errorInfo: prozessErrorInfo,
      );
      return errorInfo;
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  Future<void> onProzessCompleted() async {
    //
  }

  // ***************************************************************************
  // ***************************************************************************

  void showProzessErrorViewerDialog(BuildContext context) {
    // TODO.
  }

  // ***************************************************************************
  // ***************************************************************************

  void _refreshProzessAfterChangeViewingStage() {
    module.ui.refreshAllViews();
    FlutterArtist.storage.ui.refreshAllViews();
  }

  // ***************************************************************************
  // ***************************************************************************

  void _processNavigationIntent(
    BuildContext context, {
    Object? result,
    required NavigationIntent intent,
  }) {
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
    return DebugProzessStateView(
      prozess: this,
      vertical: vertical,
      showTitle: showTitle,
      debugProzessOptions: const DebugProzessOptions(),
      debugStageOptions: const DebugStageOptions(),
      debugFormOptions: const DebugFormOptions(),
    );
  }

  // ***************************************************************************
  // ***************************************************************************
  // ***************************************************************************

  void __assertThisXProzess(XProzess thisXProzess) {
    if (thisXProzess.prozess != this || thisXProzess.name != name) {
      throw "Error Assert prozess: ${thisXProzess.prozess} - $this";
    }
  }
}
