part of '../core.dart';

abstract class Scalar<ID extends Comparable, VALUE extends Identifiable<ID>,
        FILTER_CRITERIA extends FilterCriteria> extends _Core
    implements PrimaryFeatureModel, MnemonicScope, ClassDefViewable {
  @override
  Map<String, Type> getGenericsInfoMap() {
    return {
      "ID": ID,
      "VALUE": VALUE,
      "FILTER_CRITERIA": FILTER_CRITERIA,
    };
  }

  late final Shelf shelf;

  @override
  Shelf get module => shelf;

  @override
  Scalar<
      ID, //
      VALUE,
      FILTER_CRITERIA> get primaryModel => this;

  QueryType __lastQueryType = QueryType.realQuery;

  QueryType get lastQueryType => __lastQueryType;

  // Safe nullable parent without LateInitializationError
  Scalar? _parent;

  Scalar? get parent => _parent;

  late final debug = _ScalarDebugInfo(scalar: this);

  String? get parentScalarName => _parent?.name;

  bool get isRoot => _parent == null;

  Scalar get rootScalar => _parent == null ? this : _parent!.rootScalar;

  final List<Scalar> _childScalars;

  List<Scalar> get childScalars => List.unmodifiable(_childScalars);

  List<Scalar> get descendantScalars {
    List<Scalar> ret = [];
    for (Scalar childScalar in _childScalars) {
      ret.add(childScalar);
      ret.addAll(childScalar.descendantScalars);
    }
    return List.unmodifiable(ret);
  }

  List<Scalar> get descendantScalarsWithSameFilterModel {
    if (filterModel == null) return [];
    List<Scalar> ret = [];
    for (Scalar childScalar in _childScalars) {
      if (childScalar.filterModel != null &&
          filterModel!.name == childScalar.filterModel!.name) {
        ret.add(childScalar);
      }
      ret.addAll(childScalar.descendantScalarsWithSameFilterModel);
    }
    return ret;
  }

  List<Scalar> get ancestorScalars =>
      ascendingAncestorScalars.reversed.toList();

  List<Scalar> get lineageScalars =>
      List.unmodifiable([...ancestorScalars, this, ...descendantScalars]);

  List<Scalar> get ascendingAncestorScalars {
    List<Scalar> list = [];
    Scalar slr = this;
    while (true) {
      Scalar? p = slr.parent;
      if (p == null) break;
      list.add(p);
      slr = p;
    }
    return List.unmodifiable(list);
  }

  List<Scalar> get descendingAncestorScalars =>
      ascendingAncestorScalars.reversed.toList();

  bool isSameWith(Scalar other) {
    if (shelf.name != other.shelf.name) return false;
    return name == other.name;
  }

  bool isAncestorOf(Scalar other) {
    if (shelf.name != other.shelf.name || name == other.name) return false;
    Scalar s = other;
    while (true) {
      Scalar? p = s.parent;
      if (p == null) return false;
      if (p.name == name) return true;
      s = p;
    }
  }

  bool isDescendantOf(Scalar other) => other.isAncestorOf(this);

  final String name;

  String get _shortPathName => "${shelf.name} >> $name";

  String get pathInfo => "scalar > ${shelf.name} > $name";

  final String? registeredFilterModelName;
  final String? description;
  final ScalarConfig config;
  final ScalarEffectiveConfig effectiveConfig;

  bool __isQuerying = false;

  bool get isQuerying => __isQuerying;

  late final FilterModel<FILTER_CRITERIA> _registeredOrDefaultFilterModel;

  FilterModel<FILTER_CRITERIA> get registeredOrDefaultFilterModel =>
      _registeredOrDefaultFilterModel;

  FilterModel<FILTER_CRITERIA>? get filterModel {
    if (_registeredOrDefaultFilterModel is _DefaultFilterModel) {
      return null;
    } else {
      return _registeredOrDefaultFilterModel;
    }
  }

  late final ui = _ScalarUiComponents(scalar: this);

  // ===========================================================================
  // EMBEDDED SCALAR DATA STATE & STORAGE
  // ===========================================================================

  FilterCriteriaSnapshot<FILTER_CRITERIA>? _filterCriteriaSnapshot;
  _ScalarValueWrap<ID, VALUE> __current =
      _ScalarValueWrap<ID, VALUE>(id: null, value: null);

  ScalarDataState _scalarDataState = const ScalarDataStatePending.initial();
  PageData<VALUE>? _lastQueryResult;
  ActionResultState? _lastQueryResultState;
  int _filterCriteriaChangeCount = 0;

  PageData<VALUE>? get lastQueryResult => _lastQueryResult;

  ActionResultState? get lastQueryResultState => _lastQueryResultState;

  ScalarDataState get dataState => _scalarDataState;

  FILTER_CRITERIA? get filterCriteria =>
      _filterCriteriaSnapshot?.criteriaOrNull;

  FilterCriteriaSnapshot<FILTER_CRITERIA>? get debugXFilterCriteria =>
      _filterCriteriaSnapshot;

  VALUE? get value => __current._value;

  ID? get valueId => __current._id;

  String? get parentScalarValueId => _parent?.valueId?.toString();

  bool get hasError => scalarErrorInfo != null || filterErrorInfo != null;

  ScalarErrorInfo? get scalarErrorInfo => switch (dataState) {
        ScalarDataStatePending(:final errorInfo?) => errorInfo,
        ScalarDataStateLoadedStale(:final errorInfo?) => errorInfo,
        _ => null,
      };

  ErrorInfo? get filterErrorInfo => filterModel?.errorInfo;

  _ScalarSyncSessionState<ID>? _scalarSyncSessionState;

  void _resetScalarSyncSessionState({
    required ExecutionTrace? executionTrace,
  }) {
    _scalarSyncSessionState = null;
  }

  bool _hasReactionBookmark() => _scalarSyncSessionState != null;

  bool _isMatchScalarSyncSessionState(
      _ScalarSyncSessionState? scalarSyncSessionState) {
    if (scalarSyncSessionState == null) return false;
    return scalarSyncSessionState.parentScalarValueId == parentScalarValueId &&
        scalarSyncSessionState.filterCriteria == filterCriteria;
  }

  // ===========================================================================
  // CONSTRUCTOR
  // ===========================================================================

  Scalar({
    required this.name,
    required this.description,
    required ScalarConfig config,
    required String? filterModelName,
    required List<Scalar>? childScalars,
  })  : config = config.copy(),
        effectiveConfig = ScalarEffectiveConfig._fromConfig(config),
        registeredFilterModelName = filterModelName,
        _childScalars = childScalars ?? [] {
    for (Scalar childScalar in _childScalars) {
      childScalar._parent = this;
      childScalar._scalarDataState = const ScalarDataStateNone();
    }
  }

  XScalar<ID, VALUE> _createXScalar({
    required XFilterModel xFilterModel,
  }) {
    return XScalar<ID, VALUE>._(
      scalar: this,
      xFilterModel: xFilterModel,
    );
  }

  Set<Type> getDeclaredReactionDataTypes() {
    return effectiveConfig.reactions.map((r) => r.dataType).toSet();
  }

  Set<Type> getResolvedReactionDataTypes() {
    final declaredTypes = getDeclaredReactionDataTypes();
    final Set<Type> allEffectiveTypes = {...declaredTypes};

    for (var family in FlutterArtist.appConfig.projectionFamilies) {
      if (declaredTypes.any((type) => family.members.contains(type))) {
        allEffectiveTypes.addAll(family.members);
      }
    }
    return allEffectiveTypes;
  }

  bool isPendingOrStale({required bool requiresVisible}) {
    final bool visible = ui.hasVisibleViews(includeDescendants: true);
    if (requiresVisible && !visible) return false;
    return dataState.isPending || dataState.isLoadedStale;
  }

  bool hasAccumulatedEvents() {
    if (_scalarSyncSessionState == null) return false;
    return ui.hasVisibleViews(includeDescendants: true);
  }

  // ***************************************************************************

  void _receiveEvent({
    required ExecutionTrace executionTrace,
    required EventSourceType eventSourceType,
    required List<Type> eventDataTypes,
  }) {
    if (dataState.isNone || eventDataTypes.isEmpty) return;

    final Set<Type> scalarReactionTypes = getResolvedReactionDataTypes();
    if (scalarReactionTypes.isEmpty) return;

    final bool isEffected = DataTypeEventUtils.hasIntersection(
      scalarReactionTypes,
      eventDataTypes.toSet(),
    );

    if (isEffected) {
      _updateScalarSyncSessionState(
        executionTrace: executionTrace,
        eventSourceType: eventSourceType,
        dataTypes: eventDataTypes,
      );
    }
  }

  void _updateScalarSyncSessionState({
    required ExecutionTrace executionTrace,
    required EventSourceType eventSourceType,
    required List<Type> dataTypes,
  }) {
    if (_scalarSyncSessionState == null ||
        _scalarSyncSessionState!.filterCriteria != filterCriteria ||
        _scalarSyncSessionState!.parentScalarValueId != parentScalarValueId) {
      executionTrace.addInfo(
        codeId: "#113200",
        shortDesc:
            "Create new ${debugObjHtml(_ScalarSyncSessionState)} for ${debugObjHtml(this)}",
        parameters: {
          "parentScalarValueId": parentScalarValueId,
          "filterCriteria": filterCriteria,
        },
      );
      _scalarSyncSessionState = _ScalarSyncSessionState(
        scalar: this,
        parentScalarValueId: _parent?.valueId?.toString(),
        filterCriteria: filterCriteria,
      );
    } else {
      executionTrace.addInfo(
        codeId: "#113300",
        shortDesc:
            "${debugObjHtml(this)} use the current ${debugObjHtml(_ScalarSyncSessionState)}, no need to create.",
      );
    }
    //
    executionTrace.addInfo(
      codeId: "#113400",
      shortDesc: "Added ScalarReceivedEventInfo to session",
      parameters: {
        "eventSourceType": eventSourceType,
        "dataTypes": dataTypes,
      },
    );
    _scalarSyncSessionState?.addReceivedEventInfo(
      eventSourceType: eventSourceType,
      dataTypes: dataTypes,
    );

    if (_scalarSyncSessionState != null) {
      final nextState = ScalarDataStateUtils.calculateNewLazyDataState(
        currentScalarDataState: dataState,
        hasParentValue: _parent?.value != null,
        isRootScalar: isRoot,
        parentValueChanged: false,
        filterCriteriaChanged: false,
        hasIncomingEvent: true,
      );

      if (nextState != dataState) {
        executionTrace.addInfo(
          codeId: "#113800",
          shortDesc:
              "Transitioned ${debugObjHtml(this)} dataState to ${debugObjHtml(nextState)} due to SyncSession update",
        );
        _scalarDataState = nextState;
      }
    }
  }

  // ===========================================================================
  // EXECUTION UNIT: _unitLoadExtraDataQuickAction
  // ===========================================================================

  @_ExecutionUnitMethodAnnotation()
  @_ScalarLoadExtraDataQuickActionAnnotation()
  Future<bool> _unitLoadExtraDataQuickAction<DATA extends Object>({
    required ExecutionTrace executionTrace,
    required ExecutionUnitType executionUnitType,
    required XScalar<ID, VALUE> thisXScalar,
    required ScalarLoadExtraDataQuickActionIntent<ID, VALUE, DATA>
        executionIntent,
  }) async {
    __assertThisXScalar(thisXScalar);

    executionTrace.addInfo(
      codeId: "#040000",
      shortDesc:
          "Begin ${debugObjHtml(this)} -> ${executionUnitType.asDebugExecutionUnit()}.",
    );

    final loadResult = executionIntent.resultWrapper._setResult(
      ScalarLoadExtraDataResult(),
      objectCaller: this,
      methodName: '_unitLoadExtraDataQuickAction',
    );

    ApiResult<DATA>? result;
    try {
      executionTrace.addControllableCall(
        codeId: "#040100",
        caller: executionIntent.action,
        methodName: "performLoadExtraData",
        suffixShortDesc: "",
      );

      result = await executionIntent.action.performLoadExtraData();
    } catch (e, stackTrace) {
      final ErrorInfo errorInfo = _handleError(
        module: shelf,
        methodName:
            '${getClassName(executionIntent.action)}.performLoadExtraData',
        error: e,
        stackTrace: stackTrace,
        showSnackBar: true,
        tipDocument: null,
      );
      loadResult._setErrorInfo(errorInfo: errorInfo);
      executionTrace.addInfo(
        codeId: "#040200",
        shortDesc:
            "The ${debugObjHtml(executionIntent.action)}.performLoadExtraData() method was called with an error!",
        errorInfo: errorInfo,
      );
      return false;
    }

    bool success = true;
    if (result != null && result.error != null) {
      success = false;

      final ErrorInfo errorInfo = _handleRestError(
        shelf: shelf,
        methodName:
            "${getClassName(executionIntent.action)}.performLoadExtraData",
        message: result.error!.errorMessage,
        errorDetails: result.error!.errorDetails,
        showSnackBar: true,
        tipDocument: null,
      );
      loadResult._setErrorInfo(errorInfo: errorInfo);
      executionTrace.addInfo(
        codeId: "#040300",
        shortDesc:
            "The ${debugObjHtml(executionIntent.action)}.performLoadExtraData() method was called with an error!",
        errorInfo: errorInfo,
      );
    }

    DATA? extraData = result?.data;

    return await _showAfterScalarLoadExtraData(
      executionTrace: executionTrace,
      action: executionIntent.action,
      afterQuickAction: executionIntent.afterQuickAction,
      extraData: extraData,
      success: success,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  Future<bool> _showAfterScalarLoadExtraData<DATA extends Object>({
    required ExecutionTrace executionTrace,
    required ScalarQuickExtraDataLoadAction<DATA> action,
    required AfterScalarLoadExtraDataQuickAction afterQuickAction,
    required DATA? extraData,
    required bool success,
  }) async {
    BuildContext context = FlutterArtistCore.context;
    bool success2;
    try {
      executionTrace.addControllableCall(
        codeId: "#041000",
        caller: action,
        methodName: "onExtraDataLoaded",
        suffixShortDesc: "",
        parameters: {
          "success": success,
          "extraData": extraData,
        },
      );
      await action.onExtraDataLoaded(
        context,
        success: success,
        extraData: extraData,
      );
      success2 = true;
    } catch (e, stackTrace) {
      final errorInfo = ErrorInfo.fromError(error: e, stackTrace: stackTrace);
      executionTrace.addInfo(
        codeId: "#041300",
        shortDesc:
            "The ${debugObjHtml(action)}.onExtraDataLoaded() method was called with an error!",
        errorInfo: errorInfo,
      );
      success2 = false;
    }
    switch (afterQuickAction) {
      case AfterScalarLoadExtraDataQuickAction.none:
        break;
      case AfterScalarLoadExtraDataQuickAction.update:
        ui.refreshAllViews(withoutFilters: true);
    }
    return success2;
  }

  // ===========================================================================
  // EXECUTION UNIT: _unitClearValue
  // ===========================================================================

  @_ExecutionUnitMethodAnnotation()
  @_ScalarClearValueAnnotation()
  Future<void> _unitClearValue({
    required ExecutionTrace executionTrace,
    required ExecutionUnitType executionUnitType,
    required XScalar<ID, VALUE> thisXScalar,
    required ScalarClearValueIntent<ID, VALUE> executionIntent,
  }) async {
    __assertThisXScalar(thisXScalar);

    executionTrace.addInfo(
      codeId: "#039000",
      shortDesc:
          "Begin ${debugObjHtml(this)} -> ${executionUnitType.asDebugExecutionUnit()}.",
    );

    executionTrace.addInfo(
      codeId: "#039100",
      shortDesc: "${debugObjHtml(this)} -> Clear data and set to pending. "
          "Clear data of child scalars and set its to none."
          "${_childScalars.isEmpty ? '\n ** No children -> Nothing to do!' : ''}",
    );

    executionIntent.resultWrapper._setResult(
      ScalarClearValueResult(precheck: null),
      objectCaller: this,
      methodName: '_unitClearValue',
    );

    __clearWithDataStateAndChildrenToNonCascade(
      thisXScalar: thisXScalar,
      scalarDataState: const ScalarDataStatePending.initial(),
      errorInFilter: false,
      resetSyncSessionState: true,
    );
  }

  // ===========================================================================
  // EXECUTION UNIT: _unitQuery
  // ===========================================================================

  @_ExecutionUnitMethodAnnotation()
  @_ScalarQueryAnnotation()
  Future<void> _unitQuery({
    required ExecutionTrace executionTrace,
    required ExecutionUnitType executionUnitType,
    required XScalar<ID, VALUE> thisXScalar,
    required ScalarQueryIntent<ID, VALUE> executionIntent,
  }) async {
    __assertThisXScalar(thisXScalar);

    final QueryHint initialQueryHint = thisXScalar.queryHint;
    thisXScalar._setQueriedTrue();
    thisXScalar._createAndSetScalarExecutionIntentDone(lastIntentInfo: "Query");
    thisXScalar.resetExecutionHints();

    executionTrace.addInfo(
      codeId: "#012000",
      shortDesc:
          "${debugObjHtml(this)} -> Begin ${executionUnitType.asDebugExecutionUnit()}",
    );

    final executionResult = executionIntent.resultWrapper._setResult(
      ScalarQueryResult<ID, VALUE>._(precheck: null),
      objectCaller: this,
      methodName: '_unitQuery',
    );

    final bool provideValueContext =
        ui.hasVisibleViews(includeDescendants: true);

    final DebugScalarSyncSessionState<ID>? currentSyncSessionState =
        _scalarSyncSessionState;

    final ScalarQueryPlan<ID> queryPlan =
        ScalarQueryStrategyResolver.resolveQueryPlan<ID>(
      scalar: this,
      syncSessionState: currentSyncSessionState,
      queryHint: initialQueryHint,
      provideValueContext: provideValueContext,
    );

    if (queryPlan.action == null) {
      executionTrace.addInfo(
        codeId: "#012080",
        shortDesc: "QueryPlan action is NULL -> Skip query execution.",
        parameters: {
          "dataState": dataState,
          "value": value,
        },
      );
      return;
    }

    ScalarDataState newScalarDataState = dataState;

    final XFilterModel xFilterModel = thisXScalar.xFilterModel;
    final FilterModel filterModel = xFilterModel.filterModel;
    final FilterCriteriaSnapshot<FILTER_CRITERIA>?
        committedFilterCriteriaSnapshot =
        filterModel._committedFilterCriteriaSnapshot
            as FilterCriteriaSnapshot<FILTER_CRITERIA>?;

    if (committedFilterCriteriaSnapshot == null ||
        committedFilterCriteriaSnapshot.isError) {
      executionTrace.addInfo(
        codeId: "#012340",
        shortDesc:
            "${debugObjHtml(filterModel)} error --> clear data of ${debugObjHtml(this)} and set to error.",
      );
      executionResult._setFilterError();
      __stopQueryWithFilterErrorCascade(
        thisXScalar: thisXScalar,
        scalarErrorInfo: null,
      );
      return;
    }

    committedFilterCriteriaSnapshot
        as FilterCriteriaSnapshotSuccess<FILTER_CRITERIA>;

    // =========================================================================
    // CONTRADICTION SHORT-CIRCUIT (EmptyConditionPolicy.alwaysFalse)
    // =========================================================================
    if (committedFilterCriteriaSnapshot.filterCriteria.isContradiction) {
      executionTrace.addInfo(
        codeId: "#012360",
        shortDesc:
            "FilterCriteria evaluated to contradiction (FALSE) -> Skip performQuery() and resolve null scalar value.",
      );
      _resetScalarSyncSessionState(executionTrace: executionTrace);
      __setQueryDataWithState(
        thisXScalar: thisXScalar,
        xFilterCriteria: committedFilterCriteriaSnapshot,
        dataState: const ScalarDataStateLoadedFresh(),
        valueId: null,
        value: null,
        queryResultState: ActionResultState.success,
      );
      __clearAllChildrenScalarsToNone(thisXScalar: thisXScalar);
      return;
    }

    final bool filterCriteriaChanged = _isFilterCriteriaSnapshotChanged(
      newFilterCriteriaSnapshot: committedFilterCriteriaSnapshot,
    );

    ActionResultState queryResultState;
    ScalarErrorInfo? sclrErrorInfo;

    final performQueryMethod = ScalarErrorMethod.performQuery;
    final ID? oldValueId = __current._id;
    ID? newValueId;
    VALUE? newValue;

    try {
      __refreshQueryingState(isQuerying: true);

      executionTrace.addControllableCall(
        codeId: "#012400",
        caller: this,
        methodName: "performQuery",
        suffixShortDesc: "",
        parameters: {
          "parentScalarValue": _parent?.value,
          "filterCriteria": committedFilterCriteriaSnapshot.filterCriteria,
        },
      );

      debug._performQueryCount++;
      final ApiResult<VALUE> result = await performQuery(
        parentScalarValue: _parent?.value,
        filterCriteria: committedFilterCriteriaSnapshot.filterCriteria,
      );

      result.throwIfError();

      queryResultState = ActionResultState.success;
      newValue = result.data;
      newValueId = newValue?.id;
      _resetScalarSyncSessionState(executionTrace: executionTrace);
    } catch (e, stackTrace) {
      queryResultState = ActionResultState.fail;

      sclrErrorInfo = ScalarErrorInfo(
        scalarErrorMethod: performQueryMethod,
        error: e,
        errorStackTrace: stackTrace,
      );

      final ErrorInfo errorInfo = _handleError(
        module: shelf,
        methodName: performQueryMethod.name,
        error: e,
        stackTrace: stackTrace,
        showSnackBar: true,
        tipDocument: TipDocument.scalarPerformQuery,
      );
      executionResult._setErrorInfo(errorInfo: errorInfo);
      thisXScalar.queryResult._setErrorInfo(errorInfo: errorInfo);
    } finally {
      __refreshQueryingState(isQuerying: false);
    }

    final calculationInput = ScalarQueryCalculatorInput(
      queryResultState: queryResultState,
      scalarErrorOrigin: ScalarErrorOrigin.directFetch,
      scalarErrorInfo: sclrErrorInfo,
      currentDataState: dataState,
      filterCriteriaChanged: filterCriteriaChanged,
    );
    final ScalarQueryCalculatorResult calculationResult =
        ScalarQueryStateCalculator.calculate(calculationInput);

    newScalarDataState = calculationResult.newScalarDataState;

    if (sclrErrorInfo != null) {
      _updateStateAfterQueryError(newScalarDataState: newScalarDataState);
      final List<XScalar> descendantXScalars =
          thisXScalar.getDescendantXScalars(sameFilterOnly: true);

      __stopDescendantQueryWithError(
        descendantXScalars: descendantXScalars,
        scalarErrorOrigin: ScalarErrorOrigin.directFetch.toCascadedOrigin(),
      );
      return;
    }

    newScalarDataState = const ScalarDataStateLoadedFresh();
    __setQueryDataWithState(
      thisXScalar: thisXScalar,
      xFilterCriteria: committedFilterCriteriaSnapshot,
      dataState: newScalarDataState,
      valueId: newValueId,
      value: newValue,
      queryResultState: ActionResultState.success,
    );

    if (newValue == null) {
      __clearAllChildrenScalarsToNone(thisXScalar: thisXScalar);
      return;
    }

    if (filterCriteriaChanged || newValueId != oldValueId) {
      __clearAllChildrenScalarsToPending(thisXScalar: thisXScalar);
    }
  }

  // ===========================================================================
  // EMBEDDED INTERNAL DATA MANIPULATION
  // ===========================================================================

  void _updateStateAfterQueryError({
    required ScalarDataState newScalarDataState,
  }) {
    _lastQueryResultState = ActionResultState.fail;
    _scalarDataState = newScalarDataState;
  }

  void _clearWithDataState({required ScalarDataState scalarDataState}) {
    _scalarDataState = scalarDataState;
    __current = _ScalarValueWrap<ID, VALUE>(id: null, value: null);
    _filterCriteriaSnapshot = null;
  }

  bool _isFilterCriteriaSnapshotChanged({
    required FilterCriteriaSnapshot<FILTER_CRITERIA> newFilterCriteriaSnapshot,
  }) {
    return newFilterCriteriaSnapshot != _filterCriteriaSnapshot;
  }

  void _setScalarDataState({
    required ScalarDataState newScalarDataState,
  }) {
    _scalarDataState = newScalarDataState;
  }

  // ***************************************************************************

  void _clearValueWithDataState({
    required ScalarDataState scalarDataState,
    required bool errorInFilter,
    required bool resetSyncSessionState,
  }) {
    _scalarDataState = scalarDataState;
    if (resetSyncSessionState) {
      _resetScalarSyncSessionState(executionTrace: null);
    }
    if (hasError) {
      _lastQueryResultState = ActionResultState.fail;
      if (errorInFilter) {
        __setNewFilterCriteriaSnapshot(newXFilterCriteria: null);
      }
    }
    __current = _ScalarValueWrap<ID, VALUE>(id: null, value: null);
  }

  // ***************************************************************************

  void _updateData({
    required FilterCriteriaSnapshot<FILTER_CRITERIA>? filterCriteriaSnapshot,
    required ID? valueId,
    required VALUE? value,
    required ScalarDataState dataState,
    required ActionResultState queryResultState,
  }) {
    __setNewFilterCriteriaSnapshot(newXFilterCriteria: filterCriteriaSnapshot);
    __current = _ScalarValueWrap<ID, VALUE>(id: valueId, value: value);
    _scalarDataState = dataState;
    _lastQueryResultState = queryResultState;
  }

  void __setNewFilterCriteriaSnapshot({
    required FilterCriteriaSnapshot<FILTER_CRITERIA>? newXFilterCriteria,
  }) {
    final bool changed = _filterCriteriaSnapshot != newXFilterCriteria;
    _filterCriteriaSnapshot = newXFilterCriteria;
    if (changed) {
      _filterCriteriaChangeCount++;
    }
  }

  // ***************************************************************************

  void __stopQueryWithFilterErrorCascade({
    required XScalar thisXScalar,
    required ScalarErrorInfo? scalarErrorInfo,
  }) {
    __assertThisXScalar(thisXScalar);
    thisXScalar.queryResult._setFilterError();

    final scalarErrorOrigin = ScalarErrorOrigin.filterModel;
    const fallbackDilemmaStrategy = FallbackDilemmaStrategy.preserveStableCache;

    final ScalarDataState newScalarDataState =
        ScalarQueryStateCalculator.calculateDataStateOnError(
      currentDataState: dataState,
      scalarErrorOrigin: scalarErrorOrigin,
      scalarErrorInfo: scalarErrorInfo,
      dilemmaStrategy: fallbackDilemmaStrategy,
    );

    _lastQueryResultState = ActionResultState.fail;
    _scalarDataState = newScalarDataState;

    final List<XScalar> descendantXScalars =
        thisXScalar.getDescendantXScalars(sameFilterOnly: true);

    __stopDescendantQueryWithError(
      descendantXScalars: descendantXScalars,
      scalarErrorOrigin: scalarErrorOrigin.toCascadedOrigin(),
    );
  }

  // ***************************************************************************

  void __stopDescendantQueryWithError({
    required List<XScalar> descendantXScalars,
    required ScalarErrorOrigin scalarErrorOrigin,
  }) {
    const fallbackDilemmaStrategy = FallbackDilemmaStrategy.preserveStableCache;

    for (final descendantXScalar in descendantXScalars) {
      final descendantScalar = descendantXScalar.scalar;
      final descendantState =
          ScalarQueryStateCalculator.calculateDataStateOnError(
        currentDataState: descendantScalar.dataState,
        scalarErrorOrigin: scalarErrorOrigin,
        scalarErrorInfo: null,
        dilemmaStrategy: fallbackDilemmaStrategy,
      );
      descendantXScalar._queried = true;
      descendantScalar._lastQueryResultState = ActionResultState.fail;
      descendantScalar._setScalarDataState(
        newScalarDataState: descendantState,
      );
    }
  }

  // ***************************************************************************

  void __setQueryDataWithState({
    required XScalar thisXScalar,
    required FilterCriteriaSnapshot<FILTER_CRITERIA>? xFilterCriteria,
    required ScalarDataState dataState,
    required ID? valueId,
    required VALUE? value,
    required ActionResultState queryResultState,
  }) {
    __assertThisXScalar(thisXScalar);
    _updateData(
      filterCriteriaSnapshot: xFilterCriteria,
      dataState: dataState,
      valueId: valueId,
      value: value,
      queryResultState: queryResultState,
    );
  }

  // ***************************************************************************

  void __clearAllChildrenScalarsToNone({required XScalar thisXScalar}) {
    __assertThisXScalar(thisXScalar);
    for (var childXScalar in thisXScalar.childXScalars) {
      childXScalar.scalar.__clearWithDataStateAndChildrenToNonCascade(
        thisXScalar: childXScalar,
        scalarDataState: const ScalarDataStateNone(),
        errorInFilter: false,
        resetSyncSessionState: true,
      );
    }
  }

  // ***************************************************************************

  void __clearAllChildrenScalarsToPending({required XScalar thisXScalar}) {
    __assertThisXScalar(thisXScalar);
    for (var childXScalar in thisXScalar.childXScalars) {
      childXScalar.scalar.__clearWithDataStateAndChildrenToNonCascade(
        thisXScalar: childXScalar,
        scalarDataState: const ScalarDataStatePending.initial(),
        errorInFilter: false,
        resetSyncSessionState: true,
      );
    }
  }

  // ***************************************************************************

  void __clearWithDataStateAndChildrenToNonCascade({
    required XScalar thisXScalar,
    required ScalarDataState scalarDataState,
    required bool errorInFilter,
    required bool resetSyncSessionState,
  }) {
    __assertThisXScalar(thisXScalar);
    __clearValueWithDataState(
      thisXScalar: thisXScalar,
      scalarDataState: scalarDataState,
      errorInFilter: errorInFilter,
      resetSyncSessionState: resetSyncSessionState,
    );

    for (var childXScalar in thisXScalar.childXScalars) {
      childXScalar.scalar.__clearWithDataStateAndChildrenToNonCascade(
        thisXScalar: childXScalar,
        scalarDataState: const ScalarDataStateNone(),
        errorInFilter: false,
        resetSyncSessionState: true,
      );
    }
  }

  // ***************************************************************************

  void __clearValueWithDataState({
    required XScalar thisXScalar,
    required ScalarDataState scalarDataState,
    required bool errorInFilter,
    required bool resetSyncSessionState,
  }) {
    __assertThisXScalar(thisXScalar);
    _clearValueWithDataState(
      scalarDataState: scalarDataState,
      errorInFilter: errorInFilter,
      resetSyncSessionState: resetSyncSessionState,
    );
  }

  // ***************************************************************************

  void __refreshQueryingState({required bool isQuerying}) {
    try {
      __isQuerying = isQuerying;
      ui.refreshControlBars();
    } catch (_) {}
  }

  // ***************************************************************************

  void _broadcastScalarHidden() {
    switch (effectiveConfig.onHideAction) {
      case ScalarHiddenAction.none:
        break;
      case ScalarHiddenAction.clear:
        break;
    }
  }

  // ***************************************************************************

  bool isQueryAllowed() => true;

  bool canShowFilterCriteria() {
    ILoggedInUser? loggedInUser = FlutterArtist.loggedInUser;
    return filterModel != null &&
        loggedInUser != null &&
        loggedInUser.isSystemUser;
  }

  // ***************************************************************************
  // ***************************************************************************

  @_PrecheckMethod()
  Actionable<ScalarQueryPrecheck> checkBeforeQuery({bool checkAllow = true}) {
    return __checkBeforeQuery(checkBusy: true, checkAllow: checkAllow);
  }

  // ***************************************************************************

  @_PrecheckPrivateMethod()
  Actionable<ScalarQueryPrecheck> __checkBeforeQuery({
    required bool checkBusy,
    required bool checkAllow,
  }) {
    // Remove condition: __lockAddMoreQuery
    final bool isBusy = FlutterArtist.executor.isBusy;

    return ScalarQueryPrecheckUtils.checkBeforeQuery(
      checkBusy: checkBusy,
      isBusy: isBusy,
      checkAllow: checkAllow,
      checkQueryAllowed: () => __checkQueryAllowed(),
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  @_IsAllowPrivateMethodAnnotation()
  CheckAllowResult __checkQueryAllowed() {
    try {
      bool allow = isQueryAllowed();
      return allow ? CheckAllowResult.allowed() : CheckAllowResult.notAllowed();
    } catch (e, stackTrace) {
      return CheckAllowResult.error(
        errorInfo: ErrorInfo.fromError(error: e, stackTrace: stackTrace),
      );
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  @_PrecheckMethod()
  Actionable<ScalarClearValuePrecheck> checkBeforeClearValue() {
    return __checkBeforeClearValue(checkBusy: true);
  }

  // ***************************************************************************

  @_PrecheckPrivateMethod()
  Actionable<ScalarClearValuePrecheck> __checkBeforeClearValue({
    required bool checkBusy,
  }) {
    return ScalarClearValuePrecheckUtils.checkBeforeClearValue(
      checkBusy: checkBusy,
      isBusy: FlutterArtist.executor.isBusy,
      hasActiveViews: ui.hasVisibleViews(includeDescendants: true),
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  @_PrecheckPrivateMethod()
  Actionable<ScalarLoadExtraDataPrecheck> __checkBeforeLoadExtraData({
    required bool checkBusy,
  }) {
    return ScalarLoadExtraDataPrecheckUtils.checkBeforeLoadExtraData(
      checkBusy: checkBusy,
      isBusy: FlutterArtist.executor.isBusy,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  @_PrecheckMethod()
  Actionable<ShowFilterModelInspectorPrecheck>
      checkBeforeShowFilterModelInspector() {
    return registeredOrDefaultFilterModel.checkBeforeShowFilterModelInspector();
  }

  @_RootMethodAnnotation()
  Future<Actionable<ShowFilterModelInspectorPrecheck>>
      showDebugFilterModelInspector({
    bool showErrorSnackBar = true,
  }) async {
    return await registeredOrDefaultFilterModel.showDebugFilterModelInspector(
      locationInfo: getClassNameWithoutGenerics(this),
      showErrorSnackBar: showErrorSnackBar,
    );
  }

  @_PrecheckMethod()
  Actionable<ShowFilterCriteriaInspectorPrecheck>
      checkBeforeShowFilterCriteriaInspector() {
    return registeredOrDefaultFilterModel
        .checkBeforeShowFilterCriteriaInspector();
  }

  @_RootMethodAnnotation()
  Future<Actionable<ShowFilterCriteriaInspectorPrecheck>>
      showDebugFilterCriteriaInspector({
    bool showErrorSnackBar = true,
  }) async {
    return await registeredOrDefaultFilterModel
        .showDebugFilterCriteriaInspector(
      locationInfo: getClassNameWithoutGenerics(this),
      showErrorSnackBar: showErrorSnackBar,
    );
  }

  @_RootMethodAnnotation()
  Future<void> showScalarErrorViewerDialog(BuildContext context) async {
    if (!hasError) return;
    final ScalarErrorInfo? activeScalarErrorInfo = scalarErrorInfo;
    if (activeScalarErrorInfo != null) {
      await ScalarErrorViewerDialog.show(
        context: context,
        scalarErrorInfo: activeScalarErrorInfo,
      );
      return;
    }
    final ErrorInfo? errorInfo = filterErrorInfo;
    if (errorInfo != null) {
      await ErrorViewerDialog.show(context: context, errorInfo: errorInfo);
    }
  }

  // ===========================================================================
  // GENERICS TYPES:
  // ===========================================================================

  Type getIdType() => ID;

  Type getValueType() => VALUE;

  Type getFilterCriteriaType() => FILTER_CRITERIA;

  // ===========================================================================
  // ABSTRACT CONTRACTS
  // ===========================================================================

  @AbstractMethodAnnotation()
  Future<ApiResult<VALUE>> performQuery({
    required Object? parentScalarValue,
    required FILTER_CRITERIA filterCriteria,
  });

  // ***************************************************************************

  @_RootMethodAnnotation()
  @_ScalarQueryAnnotation()
  Future<ScalarQueryResult<ID, VALUE>> query({
    FilterPatch? filterPatch,
    FilterSyncDirective filterSyncDirective = FilterSyncDirective.useCommitted,
  }) async {
    if (filterModel != null && filterModel!.lockAddMoreQuery) {
      // IMPORTANT: Silently ignored as a no-op success.
      // Intentionally placed before CodeFlowLogger to suppress spurious
      // onChanged callbacks triggered during programmatic patchValue().
      return ScalarQueryResult<ID, VALUE>._(precheck: null);
    }

    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "query",
      parameters: {
        "filterPatch": filterPatch,
        "filterSyncDirective": filterSyncDirective,
      },
      isLibMethod: true,
    );

    final bool coalesceInFilterPanel =
        _registeredOrDefaultFilterModel._shouldCoalesceInFilterPanelContainer(
      filterPatch: filterPatch,
      queryCaller: this,
      queryMethodName: "query",
      executionTrace: executionTrace,
    );

    const bool checkAllowTrue = true;
    executionTrace.addNonControllableCall(
      codeId: "#096000",
      caller: this,
      methodName: "checkBeforeQuery",
      suffixShortDesc: "",
      parameters: {
        "checkAllow": checkAllowTrue,
      },
    );

    final Actionable<ScalarQueryPrecheck> actionable = __checkBeforeQuery(
      checkBusy: !coalesceInFilterPanel,
      checkAllow: checkAllowTrue,
    );
    if (!actionable.yes) {
      _addErrorLogActionable(
        executionTrace: executionTrace,
        traceStepCodeId: "#096100",
        prefixShortDesc: 'checkBeforeQuery()',
        module: shelf,
        actionableFalse: actionable,
        showErrSnackBar: true,
        tipDocument: null,
      );
      final failResult = ScalarQueryResult<ID, VALUE>._(
        precheck: actionable.errCode,
      );
      if (actionable.errorInfo != null) {
        failResult._setErrorInfo(errorInfo: actionable.errorInfo!);
      }
      return failResult;
    }

    if (filterModel != null) {
      filterModel!._applyFilterSyncDirective(
        filterSyncDirective: filterSyncDirective,
        filterPatch: filterPatch,
      );
    }

    final _XShelfScalarQuery xShelf = _XShelfScalarQuery(
      scalar: this,
      filterPatch: filterPatch,
    );

    if (coalesceInFilterPanel) {
      await _registeredOrDefaultFilterModel._enqueueQueryInFilterPanelContainer(
        xShelfQuery: xShelf,
      );
      return ScalarQueryResult<ID, VALUE>._(precheck: null);
    }

    FlutterArtist._rootQueue._addXRootQueueItem(xRootQueueItem: xShelf);
    await FlutterArtist.executor._executeExecutionUnitQueue();

    final xScalar = xShelf.findXScalarByName(name) as XScalar<ID, VALUE>;
    return xScalar.queryResult;
  }

  // ***************************************************************************

  @_RootMethodAnnotation()
  @_ScalarClearValueAnnotation()
  Future<ScalarClearValueResult> clearValue() async {
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "clearValue",
      parameters: {},
      isLibMethod: true,
    );
    //
    final bool checkBusyTrue = true;
    executionTrace.addNonControllableCall(
      codeId: "#095000",
      caller: this,
      methodName: "__checkBeforeClearValue",
      suffixShortDesc: "",
      parameters: {
        "checkBusy": checkBusyTrue,
      },
    );
    final Actionable<ScalarClearValuePrecheck> actionable =
        __checkBeforeClearValue(
      checkBusy: checkBusyTrue,
    );
    if (!actionable.yes) {
      _addErrorLogActionable(
        executionTrace: executionTrace,
        traceStepCodeId: "#095100",
        prefixShortDesc: '__checkBeforeClearValue()',
        module: shelf,
        actionableFalse: actionable,
        showErrSnackBar: true,
        tipDocument: null,
      );
      return ScalarClearValueResult(precheck: actionable.errCode);
    }
    final XShelf xShelf = _XShelfScalarClearValue(scalar: this);
    final XScalar thisXScalar = xShelf.findXScalarByName(name)!;
    final executionIntent =
        thisXScalar._createAndSetScalarExecutionIntentClear();
    FlutterArtist._rootQueue._addXRootQueueItem(xRootQueueItem: xShelf);
    await FlutterArtist.executor._executeExecutionUnitQueue();
    return executionIntent.result;
  }

  // ***************************************************************************
  // ***************************************************************************
  // ***************************************************************************

  @override
  Widget buildDebugStateView({
    required bool vertical,
    bool showTitle = true,
  }) {
    return DebugScalarStateView(
      scalar: this,
      vertical: vertical,
      showTitle: showTitle,
      debugScalarOptions: const DebugScalarOptions(),
    );
  }

  // ***************************************************************************
  // ***************************************************************************
  // ***************************************************************************

  void __assertThisXScalar(XScalar thisXScalar) {
    if (thisXScalar.scalar != this || thisXScalar.name != name) {
      throw "Error Assert scalar: ${thisXScalar.scalar} - $this";
    }
  }
}
