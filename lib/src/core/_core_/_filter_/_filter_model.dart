part of '../core.dart';

abstract class FilterModel<
        FILTER_CRITERIA extends FilterCriteria // EmptyFilterCriteria
        > extends _Core
    implements PrimaryFeatureModel, MnemonicScope, ClassDefViewable {
  @override
  Map<String, Type> getGenericsInfoMap() {
    return {
      "FILTER_CRITERIA": FILTER_CRITERIA,
    };
  }

  Type getFilterCriteriaType() {
    return FILTER_CRITERIA;
  }

  bool _filterCriteriaPrechecked = false;

  @override
  Shelf get module => shelf;

  @override
  FilterModel<FILTER_CRITERIA> get primaryModel => this;

  late final Shelf shelf;

  late final String name;

  final FilterModelConfig config;

  final FilterModelEffectiveConfig effectiveConfig;

  String get pathInfo {
    return "filter-model > ${shelf.name} > $name";
  }

  final List<Block> _blocks = [];

  List<Block> get blocks => List.unmodifiable(_blocks);

  final List<Scalar> _scalars = [];

  List<Scalar> get scalars => List.unmodifiable(_scalars);

  final List<LovModel> _lovModels = [];

  List<LovModel> get lovModels => List.unmodifiable(_lovModels);

  static const Duration _filterTextInputDebounceDuration =
      Duration(milliseconds: 350);

  /// Weak registry of all instantiated [FilterModel]s used to resolve which
  /// [FilterModel] owns the currently focused [FilterPanel] form across shelves.
  static final List<WeakReference<FilterModel>> _allCreatedFilterModels = [];

  /// Tracks the [FilterModel] whose [FilterPanel] is currently dispatching an
  /// `onChanged` event within the current synchronous event turn.
  static FilterModel? _currentDispatchingFilterPanelModel;

  // ===========================================================================
  // DRAFT REALM (Workspace / Input / Pending changes)
  // ===========================================================================

  /// Holds the current active draft criteria and raw map values from the UI workspace.
  FilterCriteriaSnapshot<FILTER_CRITERIA>? _draftFilterCriteriaSnapshot;

  /// The active draft criteria reflecting instant inputs in the FilterPanel workspace.
  FILTER_CRITERIA? get draftFilterCriteria =>
      _draftFilterCriteriaSnapshot?.criteriaOrNull;

  /// Diagnostic access to the draft criteria and map value wrapper.
  FilterCriteriaSnapshot<FILTER_CRITERIA>?
      get debugDraftFilterCriteriaSnapshot => _draftFilterCriteriaSnapshot;

  /// The active data state of the draft workspace (Pending, Loaded, or Error during cascade loading).
  FilterDataState get draftDataState =>
      _filterModelStructure._draftFilterDataState;

  // ===========================================================================
  // APPLIED REALM (Committed snapshot consumed by bound Blocks and Scalars)
  // ===========================================================================

  /// Holds the committed criteria snapshot that bound Blocks and Scalars actively query against.
  FilterCriteriaSnapshot<FILTER_CRITERIA>? _committedFilterCriteriaSnapshot;

  /// The committed criteria snapshot consumed by bound Blocks and Scalars.
  FILTER_CRITERIA? get committedFilterCriteria =>
      _committedFilterCriteriaSnapshot?.criteriaOrNull;

  /// Diagnostic access to the committed criteria wrapper object.
  FilterCriteriaSnapshot<FILTER_CRITERIA>?
      get debugAppliedFilterCriteriaSnapshot =>
          _committedFilterCriteriaSnapshot;

  /// The committed data state snapshot reflecting the readiness of the committed criteria.
  FilterDataState _committedDataState = FilterDataStatePending();

  /// The committed data state snapshot consumed by bound Blocks and Scalars.
  FilterDataState get committedDataState => _committedDataState;

  // ===========================================================================
  // BACKWARD COMPATIBILITY ALIASES & CRITERIA COMPARISONS
  // ===========================================================================

  /// Alias for [debugAppliedFilterCriteriaSnapshot].
  FilterCriteriaSnapshot<FILTER_CRITERIA>? get debugFilterCriteriaSnapshot =>
      _committedFilterCriteriaSnapshot;

  /// Indicates whether the draft workspace holds criteria different from the committed snapshot.
  bool get hasUncommittedCriteriaChanges {
    return draftFilterCriteria != committedFilterCriteria;
  }

  /// Indicates whether either the criteria or the data state in draft differs from committed.
  bool get hasUncommittedChanges {
    return draftFilterCriteria != committedFilterCriteria ||
        draftDataState != committedDataState;
  }

  late final _FilterModelDebugInfo debug = _FilterModelDebugInfo();

  bool __initiatedAtLeastOnce = false;

  bool get initiatedAtLeastOnce => __initiatedAtLeastOnce;

  bool __lockAddMoreQuery = false;

  bool get lockAddMoreQuery => __lockAddMoreQuery;

  bool _isDefaultFilterModel = false;

  bool get isDefaultFilterModel => _isDefaultFilterModel;

  late final FilterModelStructure _filterModelStructure;

  FilterModelStructure get filterModelStructure => _filterModelStructure;

  /// Error information resolved from the committed state.
  ErrorInfo? get errorInfo {
    return switch (committedDataState) {
      FilterDataStateError(:final errorInfo) => errorInfo,
      _ => null
    };
  }

  /// True if the committed state holds an error.
  bool get hasError {
    return committedDataState.isError;
  }

  /// Error information resolved from the draft workspace state.
  ErrorInfo? get draftErrorInfo {
    return switch (draftDataState) {
      FilterDataStateError(:final errorInfo) => errorInfo,
      _ => null
    };
  }

  /// True if the draft workspace state holds an error.
  bool get hasDraftError {
    return draftDataState.isError;
  }

  late final ui = _FilterUiComponents(filterModel: this);

  // ***************************************************************************
  // ***************************************************************************

  FilterModel({
    FilterModelConfig config = const FilterModelConfig(),
  })  : config = config.copy(),
        effectiveConfig = FilterModelEffectiveConfig._fromConfig(config) {
    _allCreatedFilterModels.add(WeakReference<FilterModel>(this));
    __defineFilterModelStructure();
  }

  // ***************************************************************************
  // ***************************************************************************

  XFilterModel _createXFilterModel({required XShelf xShelf}) {
    return XFilterModel._(
      xShelf: xShelf,
      filterModel: this,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Defines the declarative criteria and condition schema for this [FilterModel].
  @AbstractMethodAnnotation()
  FilterModelStructure defineFilterModelStructure();

  // ***************************************************************************
  // ***************************************************************************

  /// Loads option dataset ([XData]) for a [ManagedOptFilterCriterionDef].
  /// Called ONLY for [ManagedOptFilterCriterionDef]. Never called for [LookupOptFilterCriterionDef].
  @AbstractMethodAnnotation()
  Future<XData?> performLoadManagedOptTildeCriterionXData({
    required String managedOptTildeCriterionName,
    required String managedOptCriterionBaseName,
    required Object? parentOptTildeCriterionValue,
    required OptSelectionMode optSelectionMode,
  });

  // ***************************************************************************
  // DEFAULT & PATCH EXTRACTION HOOKS
  // ***************************************************************************

  /// Builds a default [FilterPatch] when this filter initializes for the first
  /// time without overriding values.
  ///
  /// Synchronous and in-memory execution. Returns `null` by default.
  FilterPatch? buildDefaultFilterPatch() {
    return null;
  }

  /// Resolves or validates a patch value for a plain tilde criterion.
  ///
  /// Return [PlainValueWrap] with `use: true` to apply the resolved value,
  /// or [PlainValueWrap.ignore] to ignore this patch entry.
  @AbstractMethodAnnotation()
  Future<PlainValueWrap> extractPatchValueForPlainTildeCriterion({
    required FilterPatchSource patchSource,
    required String tildeCriterionName,
    required String criterionBaseName,
    required String patchTildeCriterionName,
    required Object? patchValue,
  });

  /// Resolves or transforms a patch value for an option tilde criterion
  /// (managed or lookup).
  ///
  /// Note: [optTildeCriterionXData] is non-null for [ManagedOptFilterCriterionDef]
  /// and `null` for [LookupOptFilterCriterionDef].
  /// Return [OptValueWrap.ignore] to ignore this patch entry and preserve the current selection.
  @AbstractMethodAnnotation()
  Future<OptValueWrap> extractPatchValueForOptTildeCriterion({
    required FilterPatchSource patchSource,
    required String optTildeCriterionName,
    required String optCriterionBaseName,
    required String patchTildeCriterionName,
    required Object? parentOptTildeCriterionValue,
    required OptSelectionMode optSelectionMode,
    required XData? optTildeCriterionXData,
    required Object? patchValue,
  });

  // ***************************************************************************
  // ***************************************************************************

  /// Creates a strongly-typed [FILTER_CRITERIA] instance from the resolved tilde criteria map.
  @AbstractMethodAnnotation()
  FILTER_CRITERIA createNewFilterCriteria({
    required Map<String, dynamic> tildeCriteriaMap,
  });

  /// Override this method to customize TAB focus navigation between filter criteria on the UI.
  /// Return `null` or [FocusNavAction.moveNext] to use default focus traversal.
  @AbstractMethodAnnotation()
  FocusNavAction? resolveNextFocus({
    required String currentTildeCriterionName,
    required dynamic currentValue,
    required bool isCurrentFieldValid,
  });

  // ***************************************************************************
  // SNAPSHOT SYNCHRONIZATION
  // ***************************************************************************

  /// Applies the specified [FilterSyncDirective] to reconcile the draft workspace
  /// with the committed snapshot realm.
  ///
  /// If a programmatic [filterPatch] is supplied, it takes strict precedence over
  /// the directive and automatically commits the resulting snapshot to the committed realm.
  void _applyFilterSyncDirective({
    required FilterSyncDirective filterSyncDirective,
    required FilterPatch? filterPatch,
  }) {
    // 1. Programmatic Input Override:
    // When code explicitly injects a filterPatch, it is an authoritative command
    // that must be committed into the committed realm immediately.
    if (filterPatch != null) {
      _commitDraftSnapshotToCommitted();
      return;
    }

    // 2. Error Recovery: If committed is broken but draft has been fixed,
    // auto-commit the valid draft to escape the error trap.
    if (committedDataState.isError && draftDataState.isLoaded) {
      _commitDraftSnapshotToCommitted();
      return;
    }

    // 3. Interactive Workspace Reconciliation:
    switch (filterSyncDirective) {
      case FilterSyncDirective.useCommitted:
        // Preserve committed realm; do not modify draft workspace.
        break;

      case FilterSyncDirective.forceCommitDraft:
        // Unconditionally mirror draft workspace snapshot to committed realm.
        _commitDraftSnapshotToCommitted();
        break;

      case FilterSyncDirective.commitDraftIfValid:
        // Commit draft workspace snapshot only if free of validation or cascade errors.
        if (draftDataState.isLoaded) {
          _commitDraftSnapshotToCommitted();
        }
        break;

      case FilterSyncDirective.discardDraftToCommitted:
        // Roll back draft workspace and UI controls back to committed snapshot.
        discardDraftToCommitted();
        break;
    }
  }

  /// Copies the current draft workspace state and criteria to the committed snapshot.
  ///
  /// This method faithfully mirrors whatever state the draft realm currently holds
  /// (Loaded, Pending, or Error) to the committed realm.
  void _commitDraftSnapshotToCommitted() {
    final bool dataStateChanged = _committedDataState != draftDataState;
    final bool criteriaChanged =
        _committedFilterCriteriaSnapshot != _draftFilterCriteriaSnapshot;
    final bool anyChanged = dataStateChanged || criteriaChanged;
    //
    _committedFilterCriteriaSnapshot = _draftFilterCriteriaSnapshot;
    _committedDataState = draftDataState;
    // Notify bound Blocks and Scalars of state invalidation.
    if (anyChanged) {
      for (Block block in _blocks) {
        final BlockDataState blockDataState = block.dataState;
        if (blockDataState is BlockDataStatePending) {
          final BlockPendingReason reason = blockDataState.reason;
          if (reason.isFailed) {
            block._blockData._setBlockDataState(
              newBlockDataState: BlockDataStatePending(
                reason: BlockPendingReasonFilterChanged(),
              ),
            );
          }
        } else if (blockDataState is BlockDataStateLoadedStale) {
          final BlockLoadedStateStaleReason reason = blockDataState.reason;
          if (reason.isFailed) {
            block._blockData._setBlockDataState(
              newBlockDataState: BlockDataStateLoadedStale(
                reason: BlockLoadedStateStaleReasonFilterChanged(),
              ),
            );
          }
        } else if (blockDataState is BlockDataStateLoadedFresh) {
          block._blockData._setBlockDataState(
            newBlockDataState: BlockDataStateLoadedStale(
              reason: BlockLoadedStateStaleReasonFilterChanged(),
            ),
          );
        }
      }
      for (Scalar scalar in _scalars) {
        final ScalarDataState scalarDataState = scalar.dataState;
        if (scalarDataState is ScalarDataStatePending) {
          final ScalarPendingReason reason = scalarDataState.reason;
          if (reason.isFailed) {
            scalar._setScalarDataState(
              newScalarDataState: ScalarDataStatePending(
                reason: ScalarPendingReasonFilterChanged(),
              ),
            );
          }
        } else if (scalarDataState is ScalarDataStateLoadedStale) {
          final ScalarLoadedStateStaleReason reason = scalarDataState.reason;
          if (reason.isFailed) {
            scalar._setScalarDataState(
              newScalarDataState: ScalarDataStateLoadedStale(
                reason: ScalarLoadedStateStaleReasonFilterChanged(),
              ),
            );
          }
        } else if (scalarDataState is ScalarDataStateLoadedFresh) {
          scalar._setScalarDataState(
            newScalarDataState: ScalarDataStateLoadedStale(
              reason: ScalarLoadedStateStaleReasonFilterChanged(),
            ),
          );
        }
      }
    }
  }

  FilterCriteriaSnapshot<FILTER_CRITERIA> __createFilterCriteriaSnapshot({
    required Map<String, dynamic> tildeCriteriaMap,
    required FilterConditionGroupVal baseCriteria,
    required bool isPrecheck,
  }) {
    FILTER_CRITERIA filterCriteria = createNewFilterCriteria(
      tildeCriteriaMap: tildeCriteriaMap,
    );
    filterCriteria._initFilterCriteria(
      baseCriteria: baseCriteria,
      isPrecheck: isPrecheck,
    );
    return FilterCriteriaSnapshotSuccess<FILTER_CRITERIA>(
      filterCriteria: filterCriteria,
      filterCriteriaMap: tildeCriteriaMap,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  void __filterCriteriaPrecheck() {
    if (_filterCriteriaPrechecked) {
      return;
    }
    try {
      final filterCriteriaSnapshot = __createFilterCriteriaSnapshot(
        tildeCriteriaMap: {},
        baseCriteria: FilterConditionGroupVal.empty(),
        isPrecheck: true,
      );
    } on FilterModelRegisterError catch (_) {
      rethrow;
    }
    // IMPORTANT: If can not initial FilterCriteria,..
    catch (e) {
      // Do nothing.
    }
    _filterCriteriaPrechecked = true;
  }

  // ***************************************************************************
  // ***************************************************************************

  @_ExecutionUnitMethodAnnotation()
  @_FilterModelLoadDataAnnotation()
  Future<bool> _unitLoadFilterData({
    required ExecutionTrace executionTrace,
    required ExecutionUnitType executionUnitType,
    required XFilterModel thisXFilterModel,
    required FilterModelLoadIntent executionIntent,
  }) async {
    __assertThisXFilterModel(thisXFilterModel);
    thisXFilterModel._createAndSetFilterModelExecutionIntentDone();
    //
    executionTrace.addInfo(
      codeId: "#024000",
      shortDesc: "Begin ${executionUnitType.asDebugExecutionUnit()}.",
    );
    //
    final executionResult = executionIntent.resultWrapper._setResult(
      EmptyExecutionUnitResult(),
      objectCaller: this,
      methodName: '_unitLoadFilterData',
    );
    executionTrace.addInfo(
      codeId: "#024100",
      shortDesc: "Debug",
      parameters: {
        "thisXFilterModel.loadedInSession": thisXFilterModel.loadedInSession,
      },
    );
    //
    try {
      // SAME-AS: #0004
      if (!thisXFilterModel.loadedInSession) {
        final FilterPatch? filterPatch = thisXFilterModel.filterPatch;
        //
        final bool isFirstTime = !__initiatedAtLeastOnce;
        executionTrace.addInfo(
          codeId: "#024200",
          shortDesc: "Debug",
          parameters: {
            "isFirstTime": isFirstTime,
            "effectiveConfig.applyPolicy": effectiveConfig.applyPolicy,
          },
        );
        // Auto-commit on first run, instant policy, OR when recovering from an error state
        final bool recoveringFromCommittedError = committedDataState.isError;
        //
        _draftFilterCriteriaSnapshot = await _startNewFilterActivity(
          executionTrace: executionTrace,
          activityType: FilterActivityType.newFilt,
          filterPatch: filterPatch,
          formKeyInstantValuesInUI: null,
        );
        executionTrace.addInfo(
          codeId: "#024400",
          shortDesc: "Debug:",
          parameters: {
            "committedFilterCriteriaSnapshot.isError":
                _committedFilterCriteriaSnapshot?.isError,
            "draftFilterCriteriaSnapshot.isError":
                _draftFilterCriteriaSnapshot?.isError,
          },
        );
        //
        if (isFirstTime ||
            recoveringFromCommittedError ||
            effectiveConfig.applyPolicy == FilterApplyPolicy.instant ||
            thisXFilterModel.filterApplyPolicy == FilterApplyPolicy.instant) {
          executionTrace.addNonControllableCall(
            codeId: "#024300",
            caller: this,
            methodName: "_commitDraftSnapshotToCommitted",
            suffixShortDesc: "",
          );
          //
          _commitDraftSnapshotToCommitted();
        }
      }
      return true;
    } catch (e, stackTrace) {
      // TODO: Test case.
      // Never Run.
      print("ERROR _unitQuery: $stackTrace");
    } finally {
      thisXFilterModel.resetExecutionHints();
      thisXFilterModel.loadedInSession = true;
    }
    return false;
  }

  // ***************************************************************************
  // ***************************************************************************

  @_ExecutionUnitMethodAnnotation()
  @_FilterPanelChangeAnnotation()
  Future<bool> _unitFilterPanelChanged({
    required ExecutionTrace executionTrace,
    required ExecutionUnitType executionUnitType,
    required XFilterModel thisXFilterModel,
    required FilterModelFilterPanelChangeIntent executionIntent,
  }) async {
    __assertThisXFilterModel(thisXFilterModel);
    thisXFilterModel._createAndSetFilterModelExecutionIntentDone();
    //
    executionTrace.addInfo(
      codeId: "#030000",
      shortDesc:
          "${debugObjHtml(this)} -> Begin ${executionUnitType.asDebugExecutionUnit()}.",
    );
    final executionResult = executionIntent.resultWrapper._setResult(
      EmptyExecutionUnitResult(),
      objectCaller: this,
      methodName: '_unitFilterPanelChanged',
    );
    //
    try {
      FilterCriteriaSnapshot<FILTER_CRITERIA>? xFilterCriteria =
          await _startNewFilterActivity(
        executionTrace: executionTrace,
        activityType: FilterActivityType.updateFromFilterPanel,
        filterPatch: null,
        formKeyInstantValuesInUI: executionIntent.formKeyInstantValuesInUI,
      );
      // Under instant policy, auto-commit draft snapshot to committed realm.
      if (effectiveConfig.applyPolicy == FilterApplyPolicy.instant) {
        _commitDraftSnapshotToCommitted();
      }
      return xFilterCriteria != null;
    } finally {
      // Do nothing.
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  void __defineFilterModelStructure() {
    try {
      _filterModelStructure = defineFilterModelStructure();
      _filterModelStructure.filterModel = this;
      __filterCriteriaPrecheck();
    }
    // criterionBaseName is not valid:
    on FilterCriterionInvalidBaseNameError catch (e) {
      String message = "Invalid criterionBaseName '${e.criterionBaseName}'.\n"
          "@see the '${getClassNameWithoutGenerics(this)}.defineFilterModelStructure()' method for details.";
      throw AppFatalErrorUtils._createFatalAppError(message);
    }
    // fieldName is not valid:
    on FilterCriterionFieldNameInvalidError catch (e) {
      String message = "Invalid fieldName '${e.fieldName}'.\n"
          "@see the '${getClassNameWithoutGenerics(this)}.defineFilterModelStructure()' method for details.";
      throw AppFatalErrorUtils._createFatalAppError(message);
    }
    // No Field Converter:
    on FilterCriterionNoFieldValueConverterError catch (e) {
      String message =
          "Data type of '${e.criterionBaseName}' is '${e.dataType}' (Not simple data type).\n"
          "So you need to provide toFieldValue() function.\n"
          "@see the '${getClassNameWithoutGenerics(this)}.defineFilterModelStructure()' method for details.";
      throw AppFatalErrorUtils._createFatalAppError(message);
    }
    // tildeCriterionName is not valid:
    on TildeFilterCriterionNameInvalidError catch (e) {
      String message = "Invalid tildeCriterionName '${e.tildeCriterionName}'.\n"
          "@see the '${getClassNameWithoutGenerics(this)}.defineFilterModelStructure()' method for details.";
      throw AppFatalErrorUtils._createFatalAppError(message);
    }
    // parentMatchSuffix is not valid:
    on TildeFilterCriterionSuffixInvalidError catch (e) {
      String message =
          "Invalid parentMatchSuffix '${e.tildeSuffix}' (The correct examples: '~', '~1', '~min').\n"
          "@see the '${getClassNameWithoutGenerics(this)}.defineFilterModelStructure()' method for details.";
      throw AppFatalErrorUtils._createFatalAppError(message);
    }
    // criterionBaseName not found:
    on TildeFilterCriterionBaseCriterionNotFoundError catch (e) {
      String message =
          "There is no criterionBaseName '${e.criterionBaseName}' corresponding to tildeCriterionName '${e.tildeCriterionName}'.\n"
          "@see the '${getClassNameWithoutGenerics(this)}.defineFilterModelStructure()' method for details.";
      throw AppFatalErrorUtils._createFatalAppError(message);
    }
    // Duplicate criterionBaseName
    on FilterCriterionDuplicateNameError catch (e) {
      String message = "Duplicate criterionBaseName '${e.criterionBaseName}'.\n"
          "@see the '${getClassNameWithoutGenerics(this)}.defineFilterModelStructure()' method for details.";
      throw AppFatalErrorUtils._createFatalAppError(message);
    }
    // Duplicate fieldName
    on FilterCriterionDuplicateFieldNameError catch (e) {
      String message =
          "Duplicate fieldName '${e.fieldName}' (criterionBaseName:${e.criterionBaseName}).\n"
          "@see the '${getClassNameWithoutGenerics(this)}.defineFilterModelStructure()' method for details.";
      throw AppFatalErrorUtils._createFatalAppError(message);
    }
    // TildeCriterionConfig - Invalid Suffix.
    on TildeCriterionConfigInvalidSuffixError catch (e) {
      String message =
          "Invalid TildeCriterionConfig(suffix: '${e.tildeSuffix}') (criterionBaseName:${e.criterionBaseName}).\n"
          "The correct examples: '~', '~1', '~min'.\n"
          "@see the '${getClassNameWithoutGenerics(this)}.defineFilterModelStructure()' method for details.";
      throw AppFatalErrorUtils._createFatalAppError(message);
    }
    // TildeCriterionConfig - Duplicate Suffix.
    on TildeCriterionConfigDuplicationSuffixError catch (e) {
      String message =
          "Duplicate TildeCriterionConfig(suffix: '${e.tildeSuffix}') (criterionBaseName:${e.criterionBaseName}).\n"
          "@see the '${getClassNameWithoutGenerics(this)}.defineFilterModelStructure()' method for details.";
      throw AppFatalErrorUtils._createFatalAppError(message);
    }
    // Duplicate tildeCriterionName in a Group:
    on FilterConditionGroupDuplicateTildeError catch (e) {
      String message =
          "Duplicate tildeCriterionName '${e.tildeCriterionName}' in '${e.groupName}' group.\n"
          "@see the '${getClassNameWithoutGenerics(this)}.defineFilterModelStructure()' method for details.";
      throw AppFatalErrorUtils._createFatalAppError(message);
    }
    // Duplicate groupName:
    on FilterConditionGroupDuplicateNameError catch (e) {
      String message = "Duplicate groupName '${e.groupName}'.\n"
          "@see the '${getClassNameWithoutGenerics(this)}.defineFilterModelStructure()' method for details.";
      throw AppFatalErrorUtils._createFatalAppError(message);
    }
    // Invalid EmptyConditionPolicy configuration:
    on FilterConditionInvalidEmptyPolicyError catch (e) {
      String message =
          "Invalid EmptyConditionPolicy '${e.emptyPolicy.name}' on '${e.tildeCriterionName}' "
          "(operator: '${e.operator.text}').\n"
          "${e.reason}\n"
          "@see the '${getClassNameWithoutGenerics(this)}.defineFilterModelStructure()' method for details.";
      throw AppFatalErrorUtils._createFatalAppError(message);
    }
    // Invalid FilterOperator vs criterion cardinality configuration:
    on FilterConditionInvalidOperatorError catch (e) {
      String message =
          "Invalid FilterOperator '${e.operator.text}' on '${e.tildeCriterionName}' "
          "(criterion: '${e.criterionBaseName}').\n"
          "${e.reason}\n"
          "@see the '${getClassNameWithoutGenerics(this)}.defineFilterModelStructure()' method for details.";
      throw AppFatalErrorUtils._createFatalAppError(message);
    }
    // FilterCriteria class: Duplicate criterionName.
    on FilterCriteriaDuplicateCriterionError catch (e) {
      String message = "Duplicate criterionBaseName '${e.criterionBaseName}'.\n"
          "@see the '${e.filterCriteriaClassName}.registerSupportedCriteria()' method for details.";
      throw AppFatalErrorUtils._createFatalAppError(message);
    }
    // FilterCriteria class: Duplicate Field.
    on FilterCriteriaDuplicateFieldError catch (e) {
      String message = "Duplicate field '${e.field}'.\n"
          "@see the '${e.filterCriteriaClassName}.registerSupportedCriteria()' method for details.";
      throw AppFatalErrorUtils._createFatalAppError(message);
    }
    // Other Error:
    catch (e, stackTrace) {
      print(stackTrace);
      String message =
          "Unknown Error $e in${getClassNameWithoutGenerics(this)}";
      throw AppFatalErrorUtils._createFatalAppError(message);
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  // TODO: Rename?
  Map<String, dynamic> get initialCriteriaValues {
    return _filterModelStructure._initialCriteriaValues;
  }

  // TODO: Rename?
  Map<String, dynamic> get criteriaValues {
    return _filterModelStructure._currentCriteriaValues;
  }

  // ***************************************************************************
  // ***************************************************************************

  bool isDirty() {
    return _filterModelStructure._isDirty();
  }

  // ***************************************************************************
  // ***************************************************************************

  dynamic getTildeCriterionValue(String tildeCriterionName) {
    return _filterModelStructure._getCurrentCriterionValue(
      tildeCriterionName: tildeCriterionName,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  XData? getManagedOptTildeCriterionXData(String managedOptTildeCriterionName) {
    return _filterModelStructure._getManagedOptTildeCriterionXData(
      managedOptTildeCriterionName,
    );
  }

  dynamic getManagedOptTildeCriterionData(String managedOptTildeCriterionName) {
    XData? managedOptTildeCriterionXData = getManagedOptTildeCriterionXData(
      managedOptTildeCriterionName,
    );
    //
    return managedOptTildeCriterionXData?.data;
  }

  // ***************************************************************************
  // ***************************************************************************

  void _printStructureAndTempData(String prefix) {
    _filterModelStructure._printTemporaryInfo(prefix);
  }

  // ***************************************************************************
  // ***************************************************************************

  void _formKeyPatchValue({
    required Map<String, dynamic> newCurrentValue,
    bool forceOverwriteFocusedFields = false,
  }) {
    try {
      FlutterArtist._lockAddMoreQuery = true;
      __lockAddMoreQuery = true;
      final List<FormBuilderState> activeForms = ui._visibleFormBuilderStates;

      // Resolve the currently focused EditableText's owning FormBuilderFieldState once.
      final BuildContext? focusContext =
          FocusManager.instance.primaryFocus?.context;
      final bool isFocusedEditable = focusContext != null &&
          (focusContext.widget is EditableText ||
              focusContext.findAncestorStateOfType<EditableTextState>() !=
                  null);
      final FormBuilderFieldState? focusedEditableFieldState = isFocusedEditable
          ? focusContext.findAncestorStateOfType<FormBuilderFieldState>()
          : null;

      for (FormBuilderState formState in activeForms) {
        final Map<String, dynamic> filteredPatch = {};
        for (final entry in newCurrentValue.entries) {
          final FormBuilderFieldState? fieldState = formState.fields[entry.key];
          if (fieldState == null) {
            continue;
          }
          if (fieldState.value == entry.value) {
            continue;
          }
          // Avoid echo-back overwriting the TextField while the user is actively typing.
          if (!forceOverwriteFocusedFields &&
              identical(fieldState, focusedEditableFieldState)) {
            continue;
          }
          filteredPatch[entry.key] = entry.value;
        }
        if (filteredPatch.isNotEmpty) {
          formState.patchValue(filteredPatch);
        }
      }
    } finally {
      FlutterArtist._lockAddMoreQuery = false;
      __lockAddMoreQuery = false;
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Return null is error.
  @_ImportantMethodAnnotation(
      "Called after changing in FilterPanel or Querying in Block or Scalar.")
  Future<FilterCriteriaSnapshot<FILTER_CRITERIA>?> _startNewFilterActivity({
    required ExecutionTrace executionTrace,
    required FilterPatch? filterPatch,
    required FilterActivityType activityType,
    required Map<String, dynamic>? formKeyInstantValuesInUI,
  }) async {
    debug._filterActivityCount++;
    //
    if (activityType == FilterActivityType.newFilt) {
      debug._loadCount++;
    }

    FilterPatch? defaultFilterPatch;
    if (!__initiatedAtLeastOnce) {
      try {
        if (this is! _DefaultFilterModel) {
          executionTrace.addControllableCall(
            codeId: "#031010",
            caller: this,
            methodName: "buildDefaultFilterPatch",
            suffixShortDesc: "",
          );
        }
        defaultFilterPatch = buildDefaultFilterPatch();
      } catch (e, stackTrace) {
        final ErrorInfo errorInfo = _handleError(
          module: shelf,
          methodName: "buildDefaultFilterPatch",
          error: e,
          stackTrace: stackTrace,
          showSnackBar: true,
          tipDocument: null,
        );
        executionTrace.addInfo(
          codeId: "#031015",
          shortDesc:
              "The ${debugObjHtml(this)}.buildDefaultFilterPatch() method encountered an error!",
          errorInfo: errorInfo,
        );
        final dataStateError = FilterDataStateError(errorInfo: errorInfo);
        _filterModelStructure._setDraftFilterDataState(dataStateError);
        _draftFilterCriteriaSnapshot =
            FilterCriteriaSnapshotError<FILTER_CRITERIA>(
          errorInfo: errorInfo,
        );
        return _draftFilterCriteriaSnapshot;
      }
    }

    final Map<String, XVal<Object?>>? defaultPatchData =
        defaultFilterPatch?.toPatchData();
    final FilterPatchSource defaultPatchSource =
        defaultFilterPatch?.source ?? FilterPatchSource.unspecified;
    final bool hasEffectiveDefaultPatch =
        defaultPatchData != null && defaultPatchData.isNotEmpty;

    final Map<String, XVal<Object?>>? patchData = filterPatch?.toPatchData();
    final FilterPatchSource patchSource =
        filterPatch?.source ?? FilterPatchSource.unspecified;
    final bool hasEffectivePatch = patchData != null && patchData.isNotEmpty;

    final Map<String, dynamic> formKeyInstantValues =
        formKeyInstantValuesInUI ??
            _filterModelStructure._currentCriteriaValues;
    //
    if (this is! _DefaultFilterModel) {
      executionTrace.addNonControllableCall(
        codeId: "#031020",
        caller: _filterModelStructure,
        methodName: "_setupTemporaryStateForNewActivity",
        suffixShortDesc: "",
      );
    }
    try {
      if (hasEffectiveDefaultPatch) {
        _filterModelStructure
            ._validatePatchTildeCriterionNames(defaultPatchData.keys);
      }
      if (hasEffectivePatch) {
        _filterModelStructure._validatePatchTildeCriterionNames(patchData.keys);
      }
      _filterModelStructure._setupTemporaryStateForNewActivity(
        activityType: activityType,
        formKeyInstantValues: formKeyInstantValues,
      );
    } catch (e, stackTrace) {
      dynamic error = e;
      if (e is FilterCriterionTypeMismatchError) {
        // Bug: #Bug#002
        error = e.toAppError(
          filterModelName: getClassNameWithoutGenerics(this),
        );
      } else if (e is FilterManagedOptMsMismatchError) {
        // Bug: #Bug#003
        error = e.toAppError(
          filterModelName: getClassNameWithoutGenerics(this),
        );
      }
      final ErrorInfo errorInfo = _handleError(
        module: shelf,
        methodName: "_setupTemporaryStateForNewActivity",
        error: error,
        stackTrace: stackTrace,
        showSnackBar: true,
        tipDocument: null,
      );
      executionTrace.addInfo(
        codeId: "#031030",
        shortDesc:
            "The ${debugObjHtml(this)}._setupTemporaryStateForNewActivity() was called with an error.",
        errorInfo: errorInfo,
      );
      //
      final dataStateError = FilterDataStateError(errorInfo: errorInfo);
      _filterModelStructure._setDraftFilterDataState(dataStateError);
      _draftFilterCriteriaSnapshot =
          FilterCriteriaSnapshotError<FILTER_CRITERIA>(
        errorInfo: errorInfo,
      );
      return _draftFilterCriteriaSnapshot;
    }
    //
    // Apply plain criteria patches (default baseline first, then explicit override):
    //
    if (hasEffectiveDefaultPatch || hasEffectivePatch) {
      try {
        if (hasEffectiveDefaultPatch) {
          await _applyPatchDataForPlainTildeCriteria(
            executionTrace: executionTrace,
            patchSource: defaultPatchSource,
            patchData: defaultPatchData,
          );
        }
        if (hasEffectivePatch) {
          await _applyPatchDataForPlainTildeCriteria(
            executionTrace: executionTrace,
            patchSource: patchSource,
            patchData: patchData,
          );
        }
      } catch (e, stackTrace) {
        final ErrorInfo errorInfo = _handleError(
          module: shelf,
          methodName: "extractPatchValueForPlainTildeCriterion",
          error: e,
          stackTrace: stackTrace,
          showSnackBar: true,
          tipDocument: null,
        );
        //
        executionTrace.addInfo(
          codeId: "#031200",
          shortDesc:
              "The ${debugObjHtml(this)}.extractPatchValueForPlainTildeCriterion() method was called with an error.",
          errorInfo: errorInfo,
        );
        //
        final dataStateError = FilterDataStateError(errorInfo: errorInfo);
        _filterModelStructure._setDraftFilterDataState(dataStateError);
        _draftFilterCriteriaSnapshot =
            FilterCriteriaSnapshotError<FILTER_CRITERIA>(
          errorInfo: errorInfo,
        );
        return _draftFilterCriteriaSnapshot;
      }
    }
    //
    // Load OptCriterion Data (ManagedOpt & LookupOpt):
    //
    try {
      for (OptTildeFilterCriterionModel optCriterion
          in _filterModelStructure._rootOptCriterionModels) {
        executionTrace.addNonControllableCall(
          codeId: "#031040",
          caller: this,
          methodName: "_loadOptCriterionDataCascade",
          suffixShortDesc:
              "To load data for ${debugObjHtml(optCriterion)} and its descendants.",
          parameters: {
            "activityType": activityType,
            "defaultPatchData": defaultPatchData,
            "patchData": patchData,
            "parentOptTildeCriterionValue": null,
            "optCriterion": optCriterion,
            "formKeyInstantValues": formKeyInstantValues,
          },
        );
        //
        // Load OptCriterion Data and set default and selected.
        // May throw ApiError.
        //
        await _loadOptCriterionDataCascade(
          executionTrace: executionTrace,
          defaultPatchSource: defaultPatchSource,
          defaultPatchData: hasEffectiveDefaultPatch ? defaultPatchData : null,
          patchSource: patchSource,
          patchData: hasEffectivePatch ? patchData : null,
          parentOptTildeCriterionValue: null,
          optCriterion: optCriterion,
          formKeyInstantValues: formKeyInstantValues,
          activityType: activityType,
        );
      }
    } catch (e, stackTrace) {
      final FilterErrorInfo filterErrorInfo;

      if (e is FilterCriterionTypeMismatchError) {
        // Bug: #Bug#001
        filterErrorInfo = FilterErrorInfo(
          filterErrorMethod: FilterErrorMethod.unknown,
          activityType: activityType,
          tildeCriterionName: null,
          error: e.toAppError(
            filterModelName: getClassNameWithoutGenerics(this),
          ),
          errorStackTrace: stackTrace,
        );
      } else if (e is FilterMethodError) {
        filterErrorInfo = FilterErrorInfo(
          filterErrorMethod: e.filterErrorMethod,
          activityType: activityType,
          tildeCriterionName: e.tildeCriterionName,
          error: e.error,
          errorStackTrace: e.errorStackTrace,
        );
      } else {
        filterErrorInfo = FilterErrorInfo(
          filterErrorMethod: FilterErrorMethod.unknown,
          activityType: activityType,
          tildeCriterionName: null,
          error: e,
          errorStackTrace: stackTrace,
        );
      }
      final ErrorInfo errorInfo = _handleError(
        module: shelf,
        methodName: filterErrorInfo.methodName,
        error: filterErrorInfo.error,
        stackTrace: filterErrorInfo.errorStackTrace,
        showSnackBar: true,
        tipDocument: TipDocument.filterModelPerformLoadManagedOptCriterionXData,
      );
      executionTrace.addInfo(
        codeId: "#031080",
        shortDesc:
            "The ${debugObjHtml(this)}._loadOptCriterionDataCascade() was called with an error.",
        errorInfo: errorInfo,
      );
      //
      final dataStateError = FilterDataStateError(errorInfo: errorInfo);
      _filterModelStructure._setDraftFilterDataState(dataStateError);
      _draftFilterCriteriaSnapshot =
          FilterCriteriaSnapshotError<FILTER_CRITERIA>(
        errorInfo: errorInfo,
      );
      return _draftFilterCriteriaSnapshot;
    }
    //
    try {
      if (this is! _DefaultFilterModel) {
        executionTrace.addControllableCall(
          codeId: "#031420",
          caller: this,
          methodName: "createNewFilterCriteria",
          suffixShortDesc:
              "To convert criteria in type of Map to a Dart object.",
          parameters: {
            "dataMap": _filterModelStructure._tempCriteriaValues,
          },
          tipDocument: TipDocument.filterCriteria,
        );
      }
      //
      // Update Real Criteria from Temporary Criteria:
      //
      _filterModelStructure._updateTempToReal();
      //
      // IMPORTANT:
      //
      _formKeyPatchValue(
        newCurrentValue: _filterModelStructure._currentCriteriaValues,
        forceOverwriteFocusedFields: activityType == FilterActivityType.newFilt,
      );
      //
      final Map<String, dynamic> newTildeCriteriaMap = {
        ..._filterModelStructure._tempCriteriaValues
      };

      FilterConditionGroupVal baseCriteria = _filterModelStructure
          .rootConditionGroupModel
          .toFilterCriteriaGroupVal();

      // Convert Map Data to FilterCriteria Object.
      final FilterCriteriaSnapshot<FILTER_CRITERIA> newFilterCriteriaSnapshot =
          __createFilterCriteriaSnapshot(
        tildeCriteriaMap: newTildeCriteriaMap,
        baseCriteria: baseCriteria,
        isPrecheck: false,
      );
      //
      if (this is! _DefaultFilterModel) {
        executionTrace.addInfo(
          codeId: "#031460",
          shortDesc:
              "Got an instance of ${debugObjHtml(newFilterCriteriaSnapshot)} (Dart object).\n"
              "This object will be passed to the <b>@filterCriteria</b> parameter "
              "of the <b>Block.query()</b> or <b>Scalar.query()</b> method.",
          tipDocument: TipDocument.filterCriteria,
        );
      }
      //
      _draftFilterCriteriaSnapshot = newFilterCriteriaSnapshot;
      //
      __initiatedAtLeastOnce = true;
      _filterModelStructure._setDraftFilterDataState(FilterDataStateLoaded());
      //
      return _draftFilterCriteriaSnapshot;
    } catch (e, stackTrace) {
      print(stackTrace);
      final ErrorInfo errorInfo = _handleError(
        module: shelf,
        methodName: "createNewFilterCriteria",
        error: e,
        stackTrace: stackTrace,
        showSnackBar: true,
        tipDocument: null,
      );
      //
      final newDataState = FilterDataStateError(errorInfo: errorInfo);
      _filterModelStructure._setDraftFilterDataState(newDataState);
      //
      // IMPORTANT:
      //
      _formKeyPatchValue(
        newCurrentValue: _filterModelStructure._currentCriteriaValues,
        forceOverwriteFocusedFields: activityType == FilterActivityType.newFilt,
      );
      //
      _draftFilterCriteriaSnapshot =
          FilterCriteriaSnapshotError<FILTER_CRITERIA>(
        errorInfo: errorInfo,
      );
      executionTrace.addInfo(
        codeId: "#031500",
        shortDesc:
            "The ${debugObjHtml(this)}.createNewFilterCriteria() method was called with an error!",
        errorInfo: errorInfo,
      );
      return _draftFilterCriteriaSnapshot;
    }
  }

  /// Applies [patchData] entries targeting [PlainTildeFilterCriterionModel] criteria.
  Future<void> _applyPatchDataForPlainTildeCriteria({
    required ExecutionTrace executionTrace,
    required FilterPatchSource patchSource,
    required Map<String, XVal<Object?>> patchData,
  }) async {
    for (final MapEntry<String, XVal<Object?>> entry in patchData.entries) {
      final String patchTildeCriterionName = entry.key;
      final XVal<Object?> xVal = entry.value;
      if (!xVal.use) {
        continue;
      }

      final TildeFilterCriterionModel? criterionModel = _filterModelStructure
          ._getCriterionByPatchName(patchTildeCriterionName);
      if (criterionModel == null ||
          criterionModel is OptTildeFilterCriterionModel) {
        // Option criteria are processed in _loadOptCriterionDataCascade.
        continue;
      }
      if (criterionModel is! PlainTildeFilterCriterionModel) {
        throw DevError(
          errorMessage:
              "Criterion '${criterionModel.tildeCriterionName}' (patchTildeCriterionName: '$patchTildeCriterionName') is not a ${getTypeNameWithoutGenerics(PlainTildeFilterCriterionModel)} and cannot be patched.",
        );
      }

      executionTrace.addControllableCall(
        codeId: "#031140",
        caller: this,
        methodName: "extractPatchValueForPlainTildeCriterion",
        suffixShortDesc:
            "To resolve patch value for plain criterion '${criterionModel.tildeCriterionName}'.",
        parameters: {
          "patchSource": patchSource,
          "tildeCriterionName": criterionModel.tildeCriterionName,
          "criterionBaseName": criterionModel.criterionName,
          "patchTildeCriterionName": patchTildeCriterionName,
          "patchValue": xVal.value,
        },
      );

      final PlainValueWrap valueWrap =
          await extractPatchValueForPlainTildeCriterion(
        patchSource: patchSource,
        tildeCriterionName: criterionModel.tildeCriterionName,
        criterionBaseName: criterionModel.criterionName,
        patchTildeCriterionName: patchTildeCriterionName,
        patchValue: xVal.value,
      );

      if (valueWrap.use) {
        _filterModelStructure._setTempPlainCriterionValue(
          tildeCriterionName: criterionModel.tildeCriterionName,
          value: valueWrap.value,
        );
      }
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  Future<void> _loadOptCriterionDataCascade({
    required ExecutionTrace executionTrace,
    required FilterPatchSource defaultPatchSource,
    required Map<String, XVal<Object?>>? defaultPatchData,
    required FilterPatchSource patchSource,
    required Map<String, XVal<Object?>>? patchData,
    required Object? parentOptTildeCriterionValue,
    required OptTildeFilterCriterionModel optCriterion,
    required Map<String, dynamic> formKeyInstantValues,
    required FilterActivityType activityType,
  }) async {
    final String optTildeCriterionName = optCriterion.tildeCriterionName;
    final String patchTildeCriterionName = optCriterion.patchTildeCriterionName;
    final String optCriterionBaseName = optCriterion.criterionName;
    final OptSelectionMode criterionOptSelectionMode =
        optCriterion.selectionMode;
    final XVal<Object?>? defaultPatchXVal =
        defaultPatchData?[patchTildeCriterionName];
    final XVal<Object?>? patchXVal = patchData?[patchTildeCriterionName];

    executionTrace.addInfo(
      codeId: "#082000",
      shortDesc:
          "Begin of ${debugObjHtml(this)}._loadOptCriterionDataCascade() method.",
      parameters: {
        "defaultPatchData": defaultPatchData,
        "patchData": patchData,
        "parentOptTildeCriterionValue": parentOptTildeCriterionValue,
        "optCriterion": optCriterion,
        "activityType": activityType,
      },
    );

    // -------------------------------------------------------------------------
    // BRANCH A: LookupOptTildeFilterCriterionModel (No XData; Virtual ID cascade)
    // -------------------------------------------------------------------------
    if (optCriterion is LookupOptTildeFilterCriterionModel) {
      final dynamic tempCurrentLookupValue =
          _filterModelStructure._getTempCurrentCriterionValue(
        tildeCriterionName: optTildeCriterionName,
      );

      dynamic newSelectedValue = tempCurrentLookupValue;
      if (activityType == FilterActivityType.updateFromFilterPanel) {
        if (formKeyInstantValues.containsKey(optTildeCriterionName)) {
          newSelectedValue = formKeyInstantValues[optTildeCriterionName];
        }
      }

      final bool valueChanged = !optCriterion.isSameValueOrList(
        tempCurrentLookupValue,
        newSelectedValue,
      );

      optCriterion._tempCurrentValue = newSelectedValue;

      if (valueChanged) {
        _filterModelStructure._updateChildrenOptValueToNullCascade(
          optCriterion: optCriterion,
        );
      }

      OptValueWrap? inputValueWrap;
      final defaultSettingPolicy = optCriterion.defaultSettingPolicy;
      if (!__initiatedAtLeastOnce &&
          defaultSettingPolicy == DefaultSettingPolicy.onInitialOnly &&
          defaultPatchXVal != null &&
          defaultPatchXVal.use) {
        inputValueWrap = await __extractPatchValueForOptTildeCriterion(
          executionTrace: executionTrace,
          patchSource: defaultPatchSource,
          parentOptTildeCriterionValue: parentOptTildeCriterionValue,
          optTildeCriterionXData: null,
          optCriterionBaseName: optCriterionBaseName,
          optTildeCriterionName: optTildeCriterionName,
          patchTildeCriterionName: patchTildeCriterionName,
          optSelectionMode: criterionOptSelectionMode,
          patchValue: defaultPatchXVal.value,
        );
      }
      if (patchXVal != null && patchXVal.use) {
        final OptValueWrap? patchedWrap =
            await __extractPatchValueForOptTildeCriterion(
          executionTrace: executionTrace,
          patchSource: patchSource,
          parentOptTildeCriterionValue: parentOptTildeCriterionValue,
          optTildeCriterionXData: null,
          optCriterionBaseName: optCriterionBaseName,
          optTildeCriterionName: optTildeCriterionName,
          patchTildeCriterionName: patchTildeCriterionName,
          optSelectionMode: criterionOptSelectionMode,
          patchValue: patchXVal.value,
        );
        if (patchedWrap != null) {
          inputValueWrap = patchedWrap;
        }
      }

      List? currentSelectedItems;
      final dynamic tempCurrentValue =
          _filterModelStructure._getTempCurrentCriterionValue(
        tildeCriterionName: optTildeCriterionName,
      );
      if (tempCurrentValue != null) {
        if (tempCurrentValue is List) {
          currentSelectedItems =
              tempCurrentValue.isEmpty ? null : tempCurrentValue;
        } else {
          currentSelectedItems = [tempCurrentValue];
        }
      }

      List? candidateSelectedItems;
      if (inputValueWrap != null) {
        candidateSelectedItems = inputValueWrap.values;
      } else {
        candidateSelectedItems = currentSelectedItems;
      }

      if (candidateSelectedItems != null && candidateSelectedItems.isNotEmpty) {
        if (optCriterion.selectionMode == OptSelectionMode.single) {
          _formModelOrCriteriaUpdateSingle(
            optTildeCriterionName,
            candidateSelectedItems.first,
          );
        } else {
          _filterModelStructure._updateCriteriaTempValues({
            optTildeCriterionName: candidateSelectedItems,
          });
        }
      } else {
        _filterModelStructure._updateCriteriaTempValues({
          optTildeCriterionName: null,
        });
      }

      Object? tempSelectedCriterionValue =
          _filterModelStructure._getTempCurrentCriterionValue(
        tildeCriterionName: optTildeCriterionName,
      );

      if (tempSelectedCriterionValue != null) {
        for (OptTildeFilterCriterionModel child in optCriterion.children) {
          await _loadOptCriterionDataCascade(
            executionTrace: executionTrace,
            defaultPatchSource: defaultPatchSource,
            defaultPatchData: defaultPatchData,
            patchSource: patchSource,
            patchData: patchData,
            parentOptTildeCriterionValue: tempSelectedCriterionValue,
            optCriterion: child,
            activityType: activityType,
            formKeyInstantValues: formKeyInstantValues,
          );
        }
      }
      return;
    }

    // -------------------------------------------------------------------------
    // BRANCH B: ManagedOptTildeFilterCriterionModel (Real XData)
    // -------------------------------------------------------------------------
    final ManagedOptTildeFilterCriterionModel managedOptCriterion =
        optCriterion as ManagedOptTildeFilterCriterionModel;
    final String managedOptTildeCriterionName =
        managedOptCriterion.tildeCriterionName;
    final String managedOptCriterionBaseName =
        managedOptCriterion.criterionName;
    final OptSelectionMode optSelectionMode = managedOptCriterion.selectionMode;

    final OptTildeFilterCriterionModel? managedOptCriterionParent =
        managedOptCriterion.parent;
    // Get current OptCriterion data:
    XData? tempManagedOptCriterionXData =
        _filterModelStructure._getTempManagedOptCriterionXData(
      managedOptTildeCriterionName,
    );
    final dynamic tempCurrentManagedOptValue =
        _filterModelStructure._getTempCurrentCriterionValue(
            tildeCriterionName: managedOptTildeCriterionName);
    //
    dynamic newSelectedValue =
        _filterModelStructure._getTempCurrentCriterionValue(
      tildeCriterionName: managedOptTildeCriterionName,
    );
    if (activityType == FilterActivityType.updateFromFilterPanel) {
      if (formKeyInstantValues.containsKey(managedOptTildeCriterionName)) {
        newSelectedValue = formKeyInstantValues[managedOptTildeCriterionName];
      }
    }
    //
    final bool valueChanged;
    if (tempManagedOptCriterionXData == null) {
      valueChanged = false;
    } else {
      valueChanged = !tempManagedOptCriterionXData.isSameItemOrItemList(
        itemOrItemList1: tempCurrentManagedOptValue,
        itemOrItemList2: newSelectedValue,
      );
    }
    executionTrace.addInfo(
      codeId: "#082100",
      shortDesc: "Debug:",
      parameters: {
        "tempCurrentManagedOptValue": tempCurrentManagedOptValue,
        "newSelectedValue": newSelectedValue,
        "valueChanged": valueChanged,
      },
    );
    // May throw Type error here!
    managedOptCriterion._tempCurrentValue = newSelectedValue;
    //
    if (valueChanged) {
      _filterModelStructure._updateChildrenOptValueToNullCascade(
        optCriterion: managedOptCriterion,
      );
    }
    //
    if (managedOptCriterionParent != null) {
      Object? parentOptCriterionValueOLD =
          _filterModelStructure._getCurrentCriterionValue(
        tildeCriterionName: managedOptCriterionParent.tildeCriterionName,
      );
      if (managedOptCriterionParent is LookupOptTildeFilterCriterionModel) {
        bool isSame = managedOptCriterionParent.isSameValueOrList(
          parentOptCriterionValueOLD,
          parentOptTildeCriterionValue,
        );
        if (!isSame) {
          tempManagedOptCriterionXData = null;
        }
      } else {
        XData? tempManagedOptXDataParent =
            _filterModelStructure._getTempManagedOptCriterionXData(
          managedOptCriterionParent.tildeCriterionName,
        );
        if (tempManagedOptXDataParent != null) {
          bool isSame = tempManagedOptXDataParent.isSameItemOrItemList(
            itemOrItemList1: parentOptCriterionValueOLD,
            itemOrItemList2: parentOptTildeCriterionValue,
          );
          if (!isSame) {
            tempManagedOptCriterionXData = null;
          }
        } else {
          tempManagedOptCriterionXData = null;
        }
      }
    }
    //
    if (tempManagedOptCriterionXData == null) {
      _filterModelStructure._setTempManagedOptCriterionXData(
        managedOptTildeCriterionName: managedOptTildeCriterionName,
        managedOptXData: null,
      );
      // IMPORTANT:
      //  - Update from ROOTs to LEAVES
      //  - And make sure children-OptCriterion to null if parent-Value is null or not selected.
      _filterModelStructure._updateCriteriaTempValues({
        managedOptTildeCriterionName: null,
      });
    }
    bool newLoaded = false;
    if (tempManagedOptCriterionXData == null) {
      // Always increase "_loadCount" value regardless of error.
      managedOptCriterion._loadCount++;
      newLoaded = true;
      //
      try {
        executionTrace.addInfo(
          codeId: "#082300",
          shortDesc:
              "Calling ${debugObjHtml(this)}.performLoadManagedOptTildeCriterionXData():",
          parameters: {
            "patchData": patchData,
            "parentOptTildeCriterionValue": parentOptTildeCriterionValue,
            "managedOptCriterionBaseName": managedOptCriterionBaseName,
            "managedOptTildeCriterionName": managedOptTildeCriterionName,
            "optSelectionMode": optSelectionMode,
          },
        );
        // Load OptCriterion data from Rest API. May throw ApiError.
        tempManagedOptCriterionXData =
            await performLoadManagedOptTildeCriterionXData(
          parentOptTildeCriterionValue: parentOptTildeCriterionValue,
          managedOptCriterionBaseName: managedOptCriterionBaseName,
          managedOptTildeCriterionName: managedOptTildeCriterionName,
          optSelectionMode: optSelectionMode,
        );
        executionTrace.addInfo(
          codeId: "#082400",
          shortDesc: "Debug. Return value: ",
          parameters: {
            "tempManagedOptCriterionXData": tempManagedOptCriterionXData,
          },
        );
      } catch (e, stackTrace) {
        throw FilterMethodError(
          tildeCriterionName: managedOptTildeCriterionName,
          filterErrorMethod:
              FilterErrorMethod.performLoadManagedOptTildeCriterionXData,
          error: e,
          errorStackTrace: stackTrace,
        );
      }
    }
    //
    // IMPORTANT: Do not use empty list here
    // to avoid cast Error (List<dynamic> to List<ITEM>)
    //
    List? currentSelectedItems; // will be null or not empty.
    // Candidate Selected Items:
    List? candidateSelectedItems;
    if (tempManagedOptCriterionXData != null) {
      OptValueWrap? inputValueWrap;
      final defaultSettingPolicy = managedOptCriterion.defaultSettingPolicy;
      if ((!__initiatedAtLeastOnce &&
              defaultSettingPolicy == DefaultSettingPolicy.onInitialOnly) ||
          (newLoaded &&
              managedOptCriterion._tempCurrentValue == null &&
              defaultSettingPolicy == DefaultSettingPolicy.onEveryLoad)) {
        if (defaultPatchXVal != null && defaultPatchXVal.use) {
          inputValueWrap = await __extractPatchValueForOptTildeCriterion(
            executionTrace: executionTrace,
            patchSource: defaultPatchSource,
            parentOptTildeCriterionValue: parentOptTildeCriterionValue,
            optTildeCriterionXData: tempManagedOptCriterionXData,
            optCriterionBaseName: managedOptCriterionBaseName,
            optTildeCriterionName: managedOptTildeCriterionName,
            patchTildeCriterionName: patchTildeCriterionName,
            optSelectionMode: optSelectionMode,
            patchValue: defaultPatchXVal.value,
          );
        }
      }
      if (patchXVal != null && patchXVal.use) {
        final OptValueWrap? patchedWrap =
            await __extractPatchValueForOptTildeCriterion(
          executionTrace: executionTrace,
          patchSource: patchSource,
          parentOptTildeCriterionValue: parentOptTildeCriterionValue,
          optTildeCriterionXData: tempManagedOptCriterionXData,
          optCriterionBaseName: managedOptCriterionBaseName,
          optTildeCriterionName: managedOptTildeCriterionName,
          patchTildeCriterionName: patchTildeCriterionName,
          optSelectionMode: optSelectionMode,
          patchValue: patchXVal.value,
        );
        if (patchedWrap != null) {
          inputValueWrap = patchedWrap;
        }
      }
      //
      // Current selected value:
      // It can be a single value or a List.
      //
      final dynamic tempCurrentValue =
          _filterModelStructure._getTempCurrentCriterionValue(
        tildeCriterionName: managedOptTildeCriterionName,
      );
      //
      if (tempCurrentValue != null) {
        if (tempCurrentValue is List) {
          currentSelectedItems =
              tempCurrentValue.isEmpty ? null : tempCurrentValue;
        } else {
          currentSelectedItems = [tempCurrentValue];
        }
      }
      if (currentSelectedItems != null) {
        currentSelectedItems =
            tempManagedOptCriterionXData._resolveItemsFromRawData(
          dynamicValues: currentSelectedItems,
          clearOrphanItems: true,
          addOrphan: false,
        );
      }
      // Candidate Selected Items:
      if (inputValueWrap != null) {
        candidateSelectedItems = inputValueWrap.values;
      } else {
        candidateSelectedItems = currentSelectedItems;
      }
    } else {
      currentSelectedItems = null;
      candidateSelectedItems = null;
    }
    //
    executionTrace.addNonControllableCall(
      codeId: "#082600",
      caller: this,
      methodName: "_setTempManagedOptCriterionXData",
      suffixShortDesc: "",
      parameters: {
        "managedOptTildeCriterionName": managedOptTildeCriterionName,
        "managedOptXData": tempManagedOptCriterionXData,
      },
    );
    _filterModelStructure._setTempManagedOptCriterionXData(
      managedOptTildeCriterionName: managedOptTildeCriterionName,
      managedOptXData: tempManagedOptCriterionXData,
    );
    //
    if (candidateSelectedItems != null && candidateSelectedItems.isNotEmpty) {
      if (managedOptCriterion.selectionMode == OptSelectionMode.single) {
        Object? candidateSelectedItem = candidateSelectedItems.first;
        _filterModelStructure._updateCriteriaTempValues({
          managedOptTildeCriterionName: candidateSelectedItem,
        });
      } else {
        _filterModelStructure._updateCriteriaTempValues({
          managedOptTildeCriterionName: candidateSelectedItems,
        });
      }
    } else {
      _filterModelStructure._updateCriteriaTempValues({
        managedOptTildeCriterionName: null,
      });
    }
    //
    Object? tempSelectedCriterionValue =
        _filterModelStructure._getTempCurrentCriterionValue(
      tildeCriterionName: managedOptTildeCriterionName,
    );
    executionTrace.addInfo(
      codeId: "#082800",
      shortDesc: "Debug:",
      parameters: {
        "tildeCriterionName": managedOptTildeCriterionName,
        "tempSelectedCriterionValue": tempSelectedCriterionValue,
      },
    );

    if (tempSelectedCriterionValue != null) {
      for (OptTildeFilterCriterionModel child in managedOptCriterion.children) {
        await _loadOptCriterionDataCascade(
          executionTrace: executionTrace,
          defaultPatchSource: defaultPatchSource,
          defaultPatchData: defaultPatchData,
          patchSource: patchSource,
          patchData: patchData,
          parentOptTildeCriterionValue: tempSelectedCriterionValue,
          optCriterion: child,
          activityType: activityType,
          formKeyInstantValues: formKeyInstantValues,
        );
      }
    }
  }

  void _formModelOrCriteriaUpdateSingle(
    String tildeCriterionName,
    Object? singleValue,
  ) {
    _filterModelStructure._updateCriteriaTempValues({
      tildeCriterionName: singleValue,
    });
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Extracts and resolves a patch value for an option tilde criterion.
  /// Returns `null` when [extractPatchValueForOptTildeCriterion] returns [OptValueWrap.ignore].
  /// Extracts and resolves a patch value for an option tilde criterion.
  /// Returns `null` when [extractPatchValueForOptTildeCriterion] returns [OptValueWrap.ignore].
  Future<OptValueWrap?> __extractPatchValueForOptTildeCriterion({
    required ExecutionTrace executionTrace,
    required FilterPatchSource patchSource,
    required String optTildeCriterionName,
    required String optCriterionBaseName,
    required String patchTildeCriterionName,
    required Object? parentOptTildeCriterionValue,
    required OptSelectionMode optSelectionMode,
    required XData? optTildeCriterionXData,
    required Object? patchValue,
  }) async {
    executionTrace.addControllableCall(
      codeId: "#082480",
      caller: this,
      methodName: "extractPatchValueForOptTildeCriterion",
      suffixShortDesc: "",
      parameters: {
        "patchSource": patchSource,
        "optTildeCriterionName": optTildeCriterionName,
        "optCriterionBaseName": optCriterionBaseName,
        "patchTildeCriterionName": patchTildeCriterionName,
        "optSelectionMode": optSelectionMode,
        "optTildeCriterionXData": optTildeCriterionXData,
        "parentOptTildeCriterionValue": parentOptTildeCriterionValue,
        "patchValue": patchValue,
      },
    );
    final OptValueWrap valueWrap = await extractPatchValueForOptTildeCriterion(
      patchSource: patchSource,
      parentOptTildeCriterionValue: parentOptTildeCriterionValue,
      optTildeCriterionXData: optTildeCriterionXData,
      optCriterionBaseName: optCriterionBaseName,
      optTildeCriterionName: optTildeCriterionName,
      patchTildeCriterionName: patchTildeCriterionName,
      optSelectionMode: optSelectionMode,
      patchValue: patchValue,
    );
    if (!valueWrap.use) {
      return null;
    }
    return _resolveOptValueWrap(valueWrap, optTildeCriterionXData);
  }

  OptValueWrap<T> _resolveOptValueWrap<T extends Object>(
    OptValueWrap<T> valueWrap,
    XData? optTildeCriterionXData,
  ) {
    final List rawValues = valueWrap.values;
    if (optTildeCriterionXData != null) {
      final List resolved = optTildeCriterionXData._resolveItemsFromRawData(
        dynamicValues: rawValues,
        addOrphan: false,
        clearOrphanItems: true,
      );
      return OptValueWrap<T>.multi(resolved.cast<T>().toList());
    }
    return OptValueWrap<T>.multi(rawValues.cast<T>().toList());
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Used for FilterPanel.
  Map<String, dynamic> _initialValuesForFilterPanel() {
    return _filterModelStructure._currentCriteriaValues;
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Checks whether the user is currently typing inside an [EditableText]
  /// belonging to one of this [FilterModel]'s active [FilterPanel] forms.
  bool _isTypingInActiveFilterPanelTextField() {
    final BuildContext? focusContext =
        FocusManager.instance.primaryFocus?.context;
    if (focusContext == null) {
      return false;
    }
    final bool isEditable = focusContext.widget is EditableText ||
        focusContext.findAncestorStateOfType<EditableTextState>() != null;
    if (!isEditable) {
      return false;
    }
    final FormBuilderState? ownerFormState =
        focusContext.findAncestorStateOfType<FormBuilderState>();
    if (ownerFormState == null) {
      return false;
    }
    return ui._visibleFormBuilderStates.contains(ownerFormState);
  }

  /// Finds the [FilterModel] whose [FilterPanel] owns [formState], if any.
  static FilterModel? _findFilterModelOwningFormState(
    FormBuilderState formState,
  ) {
    _allCreatedFilterModels.removeWhere((ref) => ref.target == null);
    for (final WeakReference<FilterModel> ref in _allCreatedFilterModels) {
      final FilterModel? fm = ref.target;
      if (fm != null && fm.ui._visibleFormBuilderStates.contains(formState)) {
        return fm;
      }
    }
    return null;
  }

  /// Resolves which [FilterModel]'s [FilterPanel] is currently triggering an
  /// interactive `onChanged` callback, or returns `null` when the query was
  /// initiated outside any [FilterPanel] (e.g., via a toolbar Button).
  FilterModel? _resolveActiveFilterPanelOwner() {
    if (_currentDispatchingFilterPanelModel != null) {
      return _currentDispatchingFilterPanelModel;
    }
    final BuildContext? focusContext =
        FocusManager.instance.primaryFocus?.context;
    if (focusContext == null) {
      return null;
    }
    final FormBuilderState? focusedFormState =
        focusContext.findAncestorStateOfType<FormBuilderState>();
    if (focusedFormState == null) {
      return null;
    }
    if (ui._visibleFormBuilderStates.contains(focusedFormState)) {
      return this;
    }
    return _findFilterModelOwningFormState(focusedFormState);
  }

  Map<String, dynamic> _collectInstantValuesFromVisibleFilterPanels() {
    final Map<String, dynamic> values = {
      ..._filterModelStructure._currentCriteriaValues,
    };
    for (final FormBuilderState formState in ui._visibleFormBuilderStates) {
      values.addAll(formState.instantValue);
    }
    return values;
  }

  _XShelfFilterPanelChange _createFilterPanelChangeFromCurrentUI() {
    final _XShelfFilterPanelChange xShelfChange =
        _XShelfFilterPanelChange(filterModel: this);
    final XFilterModel thisXFilterModel =
        xShelfChange.findXFilterModelByName(name)!;
    thisXFilterModel._createAndSetFilterModelExecutionIntentPanelChange(
      formKeyInstantValuesInUI: _collectInstantValuesFromVisibleFilterPanels(),
    );
    return xShelfChange;
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Checks whether the current call is executing inside an active [FilterPanel]
  /// `onChanged` callback:
  /// - Reports via [_handleError] (showing a SnackBar) and throws [DevError] if the
  ///   active [FilterPanel] belongs to a DIFFERENT [FilterModel] than `this`.
  /// - Reports via [_handleError] (showing a SnackBar) and throws [DevError] if this
  ///   [FilterModel] uses [FilterApplyPolicy.instant] and a manual query without
  ///   [filterPatch] is invoked inside `onChanged`.
  /// - Returns `true` if executing inside THIS [FilterModel]'s [FilterPanel]
  ///   under [FilterApplyPolicy.explicit] with `filterPatch == null` (meaning the
  ///   query should be coalesced into this [FilterModel]'s
  ///   [_XShelfFilterPanelChangeContainer]).
  /// - Returns `false` for normal standalone queries outside a [FilterPanel].
  bool _shouldCoalesceInFilterPanelContainer({
    required ExecutionTrace? executionTrace,
    required FilterPatch? filterPatch,
    required Object queryCaller,
    required String queryMethodName,
  }) {
    final FilterModel? activePanelOwner = _resolveActiveFilterPanelOwner();
    if (activePanelOwner == null) {
      return false;
    }

    if (!identical(activePanelOwner, this)) {
      // IMPORTANT! Revisit error handling / SnackBar flood behavior when
      // separating DevError (library user misuse) from LibraryError (internal
      // framework assertion) before the v1.0 release.
      final String message =
          "Cannot call '${getClassNameWithoutGenerics(queryCaller)}.$queryMethodName()' "
          "inside the FilterPanel of ${activePanelOwner.shelf.name}. "
          "'${getClassNameWithoutGenerics(queryCaller)}' is bound to '${this.pathInfo}'. "
          "Inside a FilterPanel's onChanged callback, you may only query its owning "
          "FilterModel or a Block, Scalar, or LovModel bound to that same FilterModel.";
      final DevError devError = DevError(errorMessage: message);
      final ErrorInfo errorInfo = _handleError(
        module: shelf,
        methodName: queryMethodName,
        error: devError,
        stackTrace: StackTrace.current,
        showSnackBar: true,
        tipDocument: null,
      );
      executionTrace?.addInfo(
        codeId: "#055010",
        shortDesc: message,
        errorInfo: errorInfo,
      );
      throw devError;
    }

    if (effectiveConfig.applyPolicy == FilterApplyPolicy.instant &&
        filterPatch == null) {
      // IMPORTANT! Revisit error handling / SnackBar flood behavior when
      // separating DevError (library user misuse) from LibraryError (internal
      // framework assertion) before the v1.0 release.
      final String message =
          "Cannot call '${getClassNameWithoutGenerics(queryCaller)}.$queryMethodName()' "
          "inside the FilterPanel of ${shelf.name} because this FilterModel "
          "is configured with 'FilterApplyPolicy.instant' (which automatically "
          "executes '${effectiveConfig.instantQueryMethod.name}()' on filter changes). "
          "Remove the manual query call from onChanged, or switch to 'FilterApplyPolicy.explicit'.";
      final DevError devError = DevError(errorMessage: message);
      final ErrorInfo errorInfo = _handleError(
        module: shelf,
        methodName: queryMethodName,
        error: devError,
        stackTrace: StackTrace.current,
        showSnackBar: true,
        tipDocument: null,
      );
      executionTrace?.addInfo(
        codeId: "#055020",
        shortDesc: message,
        errorInfo: errorInfo,
      );
      throw devError;
    }

    return filterPatch == null;
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Enqueues [xShelfQuery] into this [FilterModel]'s active
  /// [_XShelfFilterPanelChangeContainer] so it executes sequentially after the
  /// panel change and debounce delay.
  Future<void> _enqueueQueryInFilterPanelContainer({
    required _XShelfBaseQuery xShelfQuery,
  }) async {
    final bool isTypingInFilterPanel = _isTypingInActiveFilterPanelTextField();
    final _XShelfFilterPanelChangeContainer targetContainer =
        FlutterArtist._rootQueue._findOrCreateFilterPanelChangeContainer(this);

    targetContainer.setQuery(
      xShelfQuery,
      fallbackPanelChange: _createFilterPanelChangeFromCurrentUI(),
      defaultDelayTimeIfNew: isTypingInFilterPanel
          ? _filterTextInputDebounceDuration
          : Duration.zero,
    );

    await FlutterArtist.executor._executeExecutionUnitQueue(
      showOverlay: false,
    );
  }

  /// Discards uncommitted draft workspace changes and restores the committed snapshot.
  void discardDraftToCommitted() {
    FlutterArtist._rootQueue
        ._findFilterPanelChangeContainer(this)
        ?.cancelPendingWork();

    _draftFilterCriteriaSnapshot = _committedFilterCriteriaSnapshot;
    _filterModelStructure._setDraftFilterDataState(_committedDataState);

    switch (_committedFilterCriteriaSnapshot) {
      case FilterCriteriaSnapshotSuccess(:final filterCriteriaMap):
        // 1. Update values into temporary workspace with cascade awareness
        _filterModelStructure._updateCriteriaTempValues(filterCriteriaMap);

        // 2. Commit temporary values to real current values
        _filterModelStructure._updateTempToReal();

        // 3. Patch UI Form controls back to committed criteria values
        _formKeyPatchValue(
          newCurrentValue: _filterModelStructure._currentCriteriaValues,
          forceOverwriteFocusedFields: true,
        );
        break;

      case FilterCriteriaSnapshotError():
      case null:
        // Committed realm is either uninitialized or in an error state.
        // No valid form map exists to patch into UI controls.
        break;
    }
  }

  /// Triggered when the user makes a change on the FilterPanel.
  @_ImportantMethodAnnotation(
      "Called when the user makes a change on the FilterPanel")
  @_FilterPanelChangeAnnotation()
  Future<void> _onChangeFromFilterPanel({
    required Map<String, dynamic> formKeyInstantValuesInUI,
  }) async {
    _currentDispatchingFilterPanelModel = this;
    scheduleMicrotask(() {
      if (identical(_currentDispatchingFilterPanelModel, this)) {
        _currentDispatchingFilterPanelModel = null;
      }
    });

    final _XShelfFilterPanelChange xShelfChange =
        _XShelfFilterPanelChange(filterModel: this);
    final XFilterModel thisXFilterModel =
        xShelfChange.findXFilterModelByName(name)!;
    thisXFilterModel._createAndSetFilterModelExecutionIntentPanelChange(
      formKeyInstantValuesInUI: formKeyInstantValuesInUI,
    );

    final Duration delayTime = _isTypingInActiveFilterPanelTextField()
        ? _filterTextInputDebounceDuration
        : Duration.zero;

    final _XShelfFilterPanelChangeContainer container =
        FlutterArtist._rootQueue._findOrCreateFilterPanelChangeContainer(this);
    container.setFilterPanelChange(
      xShelfChange,
      delayTime: delayTime,
    );

    // Under instant policy, automatically enqueue the configured FilterModel query
    // into Stage 3 so it executes after the panel change and debounce delay.
    if (effectiveConfig.applyPolicy == FilterApplyPolicy.instant) {
      final _XShelfFilterModelQuery autoQuery = _XShelfFilterModelQuery(
        filterModel: this,
        filterPatch: null,
        forceQueryAll:
            effectiveConfig.instantQueryMethod == InstantQueryMethod.queryAll,
      );
      container.setQuery(autoQuery);
    }

    await FlutterArtist.executor._executeExecutionUnitQueue(showOverlay: false);
  }

  // ***************************************************************************
  // ***************************************************************************

  void _afterBuildFilterPanel() {
    //
  }

  // ***************************************************************************
  // ***************************************************************************

  bool isEnabled() {
    return true;
  }

  // ***************************************************************************
  // ***************************************************************************

  @DebugMethodAnnotation()
  String get debugClassDefinition {
    return "${getClassName(this)}${debugClassParametersDefinition()}";
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Queries all [Scalar]s and [Block]s bound to this [FilterModel],
  /// regardless of whether they are currently visible on the UI.
  @_RootMethodAnnotation()
  @_ReturnExecutionUnitResultMethodAnnotation()
  Future<FilterModelQueryResult> queryAll({
    FilterPatch? filterPatch,
  }) async {
    if (__lockAddMoreQuery) {
      // IMPORTANT: Silently ignored as a no-op success.
      // Intentionally placed before CodeFlowLogger to suppress spurious
      // onChanged callbacks triggered during programmatic patchValue().
      return FilterModelQueryResult();
    }
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "queryAll",
      parameters: {
        "filterPatch": filterPatch,
      },
      isLibMethod: true,
    );

    executionTrace.addInfo(
      codeId: "#089100",
      shortDesc: "Debug",
      parameters: {
        "committedFilterCriteriaSnapshot.isError":
            _committedFilterCriteriaSnapshot?.isError,
        "draftFilterCriteriaSnapshot.isError":
            _draftFilterCriteriaSnapshot?.isError,
      },
    );

    // Test Cases: [48b] - query() & queryAll() - Block.
    // Test Cases: [80b] - query() & queryAll() - Scalar.
    return await __query(
      executionTrace: executionTrace,
      methodName: "queryAll",
      filterPatch: filterPatch,
      forceQueryAll: true,
    );
  }

  /// Queries all [Scalar]s and [Block]s bound to this [FilterModel]
  /// that are currently visible on the UI.
  ///
  /// Any bound [Scalar] or [Block] that is not visible will transition to a lazy state.
  @_RootMethodAnnotation()
  @_ReturnExecutionUnitResultMethodAnnotation()
  Future<FilterModelQueryResult> query({
    FilterPatch? filterPatch,
  }) async {
    if (__lockAddMoreQuery) {
      // IMPORTANT: Silently ignored as a no-op success.
      // Intentionally placed before CodeFlowLogger to suppress spurious
      // onChanged callbacks triggered during programmatic patchValue().
      return FilterModelQueryResult();
    }
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "query",
      parameters: {
        "filterPatch": filterPatch,
      },
      isLibMethod: true,
    );

    // Test Cases: [48b] - query() & queryAll().
    return await __query(
      executionTrace: executionTrace,
      methodName: "query",
      filterPatch: filterPatch,
      forceQueryAll: false,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  Future<FilterModelQueryResult> __query({
    required ExecutionTrace executionTrace,
    FilterPatch? filterPatch,
    required String methodName,
    required bool forceQueryAll,
  }) async {
    final bool coalesceInFilterPanel = _shouldCoalesceInFilterPanelContainer(
      executionTrace: executionTrace,
      filterPatch: filterPatch,
      queryCaller: this,
      queryMethodName: methodName,
    );

    executionTrace.addNonControllableCall(
      codeId: "#055000",
      caller: this,
      methodName: "checkBeforeQuery",
      suffixShortDesc: "",
      parameters: {},
    );

    final _XShelfFilterModelQuery xShelfQuery = _XShelfFilterModelQuery(
      filterModel: this,
      filterPatch: filterPatch,
      forceQueryAll: forceQueryAll,
    );

    if (coalesceInFilterPanel) {
      await _enqueueQueryInFilterPanelContainer(
        xShelfQuery: xShelfQuery,
      );
      return FilterModelQueryResult(
        precheck: null,
        errorInfo: errorInfo,
      );
    }

    // Commit current draft snapshot to committed realm before standalone query dispatch.
    _commitDraftSnapshotToCommitted();

    executionTrace.addInfo(
      codeId: "#055600",
      shortDesc: "Creating <b>$_XShelfFilterModelQuery</b>..",
    );

    FlutterArtist._rootQueue._addXRootQueueItem(xRootQueueItem: xShelfQuery);
    await FlutterArtist.executor._executeExecutionUnitQueue();

    return FilterModelQueryResult(
      precheck: null,
      errorInfo: errorInfo,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Evaluates whether [query] or [queryAll] is permitted on this [FilterModel].
  @_PrecheckMethod()
  Actionable<FilterModelQueryPrecheck> checkBeforeQuery() {
    return __checkBeforeQuery(checkBusy: true);
  }

  @_PrecheckPrivateMethod()
  Actionable<FilterModelQueryPrecheck> __checkBeforeQuery({
    required bool checkBusy,
  }) {
    final bool isBusy = FlutterArtist.executor.isBusy;

    return FilterModelQueryPrecheckUtils.checkBeforeQuery(
      checkBusy: checkBusy,
      isBusy: isBusy,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Checks whether the full FilterModel debug inspector dialog can be opened.
  @_PrecheckMethod()
  Actionable<ShowFilterModelInspectorPrecheck>
      checkBeforeShowFilterModelInspector() {
    return ShowFilterModelInspectorPrecheckUtils
        .checkBeforeShowFilterModelInspector(
      hasFilterModel: this is! _DefaultFilterModel,
      loggedInUser: FlutterArtist.loggedInUser,
    );
  }

  /// Opens the full FilterModel debug inspector dialog if permitted.
  ///
  /// Displays an error snackbar using the precheck's [message] and [details]
  /// if the precheck fails and [showErrorSnackBar] is `true`.
  @_RootMethodAnnotation()
  Future<Actionable<ShowFilterModelInspectorPrecheck>>
      showDebugFilterModelInspector({
    String locationInfo = '',
    bool showErrorSnackBar = true,
  }) async {
    final Actionable<ShowFilterModelInspectorPrecheck> actionable =
        checkBeforeShowFilterModelInspector();

    if (!actionable.yes) {
      if (showErrorSnackBar) {
        final ShowFilterModelInspectorPrecheck err = actionable.errCode!;
        this.showErrorSnackBar(
          message: err.message,
          errorDetails: err.details,
        );
      }
      return actionable;
    }

    final BuildContext context = FlutterArtistCore.context;
    await DebugViewerDialog.openDebugFilterModelInspector(
      context: context,
      locationInfo: locationInfo,
      filterModel: this,
    );
    return actionable;
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Checks whether the debug filter criteria / filter model inspector dialog can be opened.
  @_PrecheckMethod()
  Actionable<ShowFilterCriteriaInspectorPrecheck>
      checkBeforeShowFilterCriteriaInspector() {
    return ShowFilterCriteriaInspectorPrecheckUtils
        .checkBeforeShowFilterCriteriaInspector(
      hasFilterModel: this is! _DefaultFilterModel,
      loggedInUser: FlutterArtist.loggedInUser,
    );
  }

  /// Opens the debug filter criteria / filter model inspector dialog if permitted.
  ///
  /// Displays an error snackbar using the precheck's [message] and [details]
  /// if the precheck fails and [showErrorSnackBar] is `true`.
  @_RootMethodAnnotation()
  Future<Actionable<ShowFilterCriteriaInspectorPrecheck>>
      showDebugFilterCriteriaInspector({
    String locationInfo = '',
    bool showErrorSnackBar = true,
  }) async {
    final Actionable<ShowFilterCriteriaInspectorPrecheck> actionable =
        checkBeforeShowFilterCriteriaInspector();

    if (!actionable.yes) {
      if (showErrorSnackBar) {
        final ShowFilterCriteriaInspectorPrecheck err = actionable.errCode!;
        this.showErrorSnackBar(
          message: err.message,
          errorDetails: err.details,
        );
      }
      return actionable;
    }

    final BuildContext context = FlutterArtistCore.context;
    await DebugViewerDialog.openDebugFilterCriteriaInspector(
      context: context,
      locationInfo: locationInfo,
      filterModel: this,
    );
    return actionable;
  }

  // ***************************************************************************
  // ***************************************************************************

  OptTildeFilterCriterionModel? findOptFilterCriterion({
    required String optTildeCriterionName,
  }) {
    return _filterModelStructure._findOptFilterCriterion(
      optTildeCriterionName: optTildeCriterionName,
    );
  }

  // SAME-AS: #0009 (form)
  ManagedOptTildeFilterCriterionModel? findManagedOptFilterCriterion({
    required String managedOptTildeCriterionName,
  }) {
    return _filterModelStructure._findManagedOptFilterCriterion(
      managedOptTildeCriterionName: managedOptTildeCriterionName,
    );
  }

  LookupOptTildeFilterCriterionModel? findLookupOptFilterCriterion({
    required String lookupOptTildeCriterionName,
  }) {
    return _filterModelStructure._findLookupOptFilterCriterion(
      lookupOptTildeCriterionName: lookupOptTildeCriterionName,
    );
  }

  // SAME-AS: #0008 (formModel.debugGetManagedOptPropLoadCount())
  int debugGetManagedOptCriteriaLoadCount(String managedOptTildeCriterionName) {
    return _filterModelStructure._debugGetManagedOptCriterionLoadCount(
      managedOptTildeCriterionName: managedOptTildeCriterionName,
    );
  }

  // ***************************************************************************
  // ***************************************************************************
  // ***************************************************************************

  @override
  Widget buildDebugStateView({
    required bool vertical,
    bool showTitle = true,
  }) {
    return DebugFilterModelStateView(
      filterModel: this,
      vertical: vertical,
      showTitle: showTitle,
      debugFilterOptions: DebugFilterOptions(),
    );
  }

  // ***************************************************************************
  // ***************************************************************************
  // ***************************************************************************

  void __assertThisXFilterModel(XFilterModel thisXFilterModel) {
    if (!identical(thisXFilterModel.filterModel, this)) {
      String message =
          "Error Assert filter model: ${thisXFilterModel.filterModel} - $this";
      print("FATAL ERROR: $message");
      throw message;
    }
  }
}
