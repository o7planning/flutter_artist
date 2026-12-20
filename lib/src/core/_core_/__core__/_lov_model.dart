part of '../core.dart';

/// Lightweight, read-only List of Values (LOV) model supporting filtering,
/// sorting, pagination, event-driven invalidation, and configurable single
/// or multi-item selection.
///
/// Unlike [Block], a [LovModel]:
/// - Has no `ITEM_DETAIL`, no [FormModel], and no parent/child hierarchy.
/// - Owns its [FilterModel] directly (not shared with other Blocks or Scalars).
/// - Does not perform CRUD mutations or broadcast domain events.
abstract class LovModel<
        ID extends Comparable,
        ITEM extends Identifiable<ID>,
        FILTER_CRITERIA extends FilterCriteria // EmptyFilterCriteria
        > extends _Core
    implements DatasetModel<ID, ITEM>, MnemonicScope, ClassDefViewable {
  @override
  Map<String, Type> getGenericsInfoMap() {
    return {
      "ID": ID,
      "ITEM": ITEM,
      "FILTER_CRITERIA": FILTER_CRITERIA,
    };
  }

  /// Owner Shelf (either a local feature Shelf or the hidden GlobalLovShelf).
  @override
  late final Shelf shelf;

  Shelf get module => shelf;

  /// Unique LOV name within its owning [shelf].
  @override
  final String name;

  @override
  final String? description;

  String get _shortPathName => "${shelf.name} > $name";

  String get pathInfo => "lov > ${shelf.name} > $name";

  final LovModelConfig config;

  // TODO: Introduce LovEffectiveConfig if default normalization is needed.
  LovSelectionMode get selectionMode => config.selectionMode;

  bool __isQuerying = false;

  @override
  bool get isQuerying => __isQuerying;

  // ***************************************************************************
  // *** DIRECT FILTER & SORT MODELS *******************************************
  // ***************************************************************************

  late final FilterModel<FILTER_CRITERIA>? _registeredFilterModel;

  /// Directly owned FilterModel (not shared with Blocks or Scalars).
  /// Falls back to a default no-op FilterModel if none is provided.
  late final FilterModel<FILTER_CRITERIA> _registeredOrDefaultFilterModel;

  FilterModel<FILTER_CRITERIA> get ownedOrDefaultFilterModel =>
      _registeredOrDefaultFilterModel;

  /// Returns the custom [FilterModel] declared for this LOV, or `null` if none.
  @override
  FilterModel<FILTER_CRITERIA>? get filterModel {
    if (_registeredOrDefaultFilterModel is _DefaultFilterModel) {
      return null;
    }
    return _registeredOrDefaultFilterModel;
  }

  late final SortModel<ITEM>? _clientSideSortModel;

  late final SortModel<ITEM>? _serverSideSortModel;

  @override
  SortModel<ITEM>? get clientSideSortModel => _clientSideSortModel;

  @override
  SortModel<ITEM>? get serverSideSortModel => _serverSideSortModel;

  // ***************************************************************************
  // *** DATA STATE & STORAGE **************************************************
  // ***************************************************************************

  final List<ITEM> _items = [];
  final List<ITEM> _selectedItems = [];

  /// Transient keyboard/cursor highlight pointer within [_items].
  /// Unlike [Block.currentItem], changing this never triggers detail fetches
  /// or asynchronous execution units.
  ITEM? _highlightedItem;

  LovDataState _dataState = const LovDataStatePending.initial();

  FilterCriteriaSnapshot<FILTER_CRITERIA>? _filterCriteriaSnapshot;

  PageData<ITEM>? _lastQueryResult;

  ActionResultState? _lastQueryResultState;

  QueryType _lastQueryType = QueryType.realQuery;

  late final Pageable? _initialPageable;
  late Pageable? _pageable;
  PaginationInfo? _paginationInfo = PaginationInfo.empty();

  @override
  LovDataState get dataState => _dataState;

  @override
  PageData<ITEM>? get lastQueryResult => _lastQueryResult;

  @override
  ActionResultState? get lastQueryResultState => _lastQueryResultState;

  @override
  FILTER_CRITERIA? get filterCriteria =>
      _filterCriteriaSnapshot?.criteriaOrNull;

  FilterCriteriaSnapshot<FILTER_CRITERIA>? get debugFilterCriteriaSnapshot =>
      _filterCriteriaSnapshot;

  /// Indicates whether the LOV's FilterPanel has uncommitted draft changes.
  bool get hasUnappliedFilter =>
      filterModel != null && filterModel!.draftFilterCriteria != filterCriteria;

  @override
  bool get hasError => lovErrorInfo != null || filterErrorInfo != null;

  LovModelErrorInfo? get lovErrorInfo {
    return switch (dataState) {
      LovDataStatePending(:final errorInfo?) => errorInfo,
      LovDataStateLoadedStale(:final errorInfo?) => errorInfo,
      _ => null,
    };
  }

  ErrorInfo? get filterErrorInfo => filterModel?.errorInfo;

  late final ui = _LovUiComponents(lovModel: this);

  // TODO: Wire dedicated _LovDebugInfo when needed.
  // late final debug = _LovDebugInfo<ID>(lovModel: this);

  // ***************************************************************************
  // *** CONSTRUCTOR ***********************************************************
  // ***************************************************************************

  LovModel({
    required this.name,
    required this.description,
    LovModelConfig config = const LovModelConfig(),
    FilterModel<FILTER_CRITERIA>? filterModel,
    SortModelBuilder<ITEM>? sortModelBuilder,
  }) : config = config.copy() {
    _initialPageable = this.config.pageable?.copy();
    _pageable = this.config.pageable?.copy();
    _registeredFilterModel = filterModel;

    _serverSideSortModel = sortModelBuilder?.createServerSideSortModel();
    _clientSideSortModel =
        this.config.clientSideSortStrategy != SortStrategy.modelBased
            ? null
            : sortModelBuilder?.createClientSideSortModel();
  }

  // ***************************************************************************

  XLovModel<ID, ITEM> _createXLovModel({required XFilterModel xFilterModel}) {
    return XLovModel<ID, ITEM>._(
      lovModel: this,
      xFilterModel: xFilterModel,
    );
  }

  // ***************************************************************************
  // *** TYPES *****************************************************************
  // ***************************************************************************

  @override
  Type getItemIdType() => ID;

  @override
  Type getItemType() => ITEM;

  Type getFilterCriteriaType() => FILTER_CRITERIA;

  ID _getItemIdInternal(ITEM item) => item.id;

  // ***************************************************************************
  // *** ABSTRACT API CONTRACT *************************************************
  // ***************************************************************************

  /// Executes the remote lookup query for this LOV.
  ///
  /// - [filterCriteria]: Committed criteria from this LOV's [FilterModel].
  /// - [sortableCriteria]: Active server-side sort specification.
  /// - [pageable]: Guaranteed `null` in [BlockNativeQueryMode.fullQuery] and
  ///   non-null in [BlockNativeQueryMode.pageableQuery].
  @AbstractMethodAnnotation()
  Future<ApiResult<PageData<ITEM>?>> performQuery({
    required FILTER_CRITERIA filterCriteria,
    required SortableCriteria sortableCriteria,
    required Pageable? pageable,
  });

  // ***************************************************************************
  // *** EVENT REACTION (READ-ONLY INVALIDATION) *******************************
  // ***************************************************************************

  Set<Type> getDeclaredReactionDataTypes() {
    if (!config.eventReactionEnabled) {
      return {};
    }
    return {ITEM, ...config.reactionDataTypes};
  }

  Set<Type> getResolvedReactionDataTypes() {
    final declaredTypes = getDeclaredReactionDataTypes();
    if (declaredTypes.isEmpty) {
      return {};
    }
    return DataTypeEventUtils.getProjectionsDataTypes(declaredTypes);
  }

  /// Marks loaded LOV data as stale when an external domain mutation affects
  /// any resolved reaction data type.
  void _receiveEvent({
    required ExecutionTrace executionTrace,
    required List<Type> eventDataTypes,
  }) {
    if (eventDataTypes.isEmpty) {
      return;
    }
    final reactionTypes = getResolvedReactionDataTypes();
    if (reactionTypes.isEmpty) {
      return;
    }
    if (!DataTypeEventUtils.hasIntersection(
      reactionTypes,
      eventDataTypes.toSet(),
    )) {
      return;
    }

    if (_dataState is LovDataStateLoadedFresh) {
      _dataState = LovDataStateLoadedStale.event();
    } else if (_dataState is LovDataStateLoadedStale) {
      final currentStale = _dataState as LovDataStateLoadedStale;
      _dataState = LovDataStateLoadedStale.event(
        retainedFailureReason: currentStale.underlyingFailureReason,
      );
    }
  }

  // ***************************************************************************
  // *** QUERY & LIFECYCLE OPERATIONS ******************************************
  // ***************************************************************************

  @_PrecheckMethod()
  Actionable<LovQueryPrecheck> checkBeforeQuery({
    Pageable? pageable,
    bool checkAllow = true,
  }) {
    return __checkBeforeQuery(
      checkBusy: true,
      checkAllow: checkAllow,
      qryMethod: BlockQryMethodName.query,
      specifiedPageable: pageable,
    ).actionable;
  }

  @_PrecheckMethod()
  Actionable<LovQueryPrecheck> checkBeforeQueryNextPage({
    bool checkAllow = true,
  }) {
    return __checkBeforeQuery(
      checkBusy: true,
      checkAllow: checkAllow,
      qryMethod: BlockQryMethodName.queryNextPage,
      specifiedPageable: null,
    ).actionable;
  }

  @_PrecheckMethod()
  Actionable<LovQueryPrecheck> checkBeforeQueryPreviousPage({
    bool checkAllow = true,
  }) {
    return __checkBeforeQuery(
      checkBusy: true,
      checkAllow: checkAllow,
      qryMethod: BlockQryMethodName.queryPreviousPage,
      specifiedPageable: null,
    ).actionable;
  }

  @_PrecheckMethod()
  Actionable<LovQueryPrecheck> checkBeforeQueryMore({
    bool checkAllow = true,
  }) {
    return __checkBeforeQuery(
      checkBusy: true,
      checkAllow: checkAllow,
      qryMethod: BlockQryMethodName.queryMore,
      specifiedPageable: null,
    ).actionable;
  }

  @_PrecheckPrivateMethod()
  LovQueryPrecheckResult __checkBeforeQuery({
    required bool checkBusy,
    required bool checkAllow,
    required BlockQryMethodName qryMethod,
    required Pageable? specifiedPageable,
  }) {
    return LovQueryPrecheckUtils.checkBeforeQuery(
      checkBusy: checkBusy,
      checkAllow: checkAllow,
      isBusy: FlutterArtist.isQueryLocked,
      qryMethod: qryMethod,
      nativeQueryMode: config.nativeQueryMode,
      lastQueryType: _lastQueryType,
      defaultPageable: config.pageable ?? Pageable(pageSize: null),
      currentPagination: _paginationInfo,
      specifiedPageable: specifiedPageable,
      checkQueryAllowed: _checkQueryAllowed,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Queries the LOV dataset using the active or patched filter criteria.
  @override
  @nonVirtual
  @_RootMethodAnnotation()
  Future<LovQueryResult<ID, ITEM>> query({
    FilterPatch? filterPatch,
    Pageable? pageable,
    FilterSyncDirective filterSyncDirective = FilterSyncDirective.useCommitted,
  }) async {
    if (filterModel != null && filterModel!.lockAddMoreQuery) {
      return LovQueryResult<ID, ITEM>._();
    }
    return await __queryInternal(
      methodName: 'query',
      qryMethod: BlockQryMethodName.query,
      filterPatch: filterPatch,
      specifiedPageable: pageable,
      listUpdateStrategy: ListUpdateStrategy.replace,
      filterSyncDirective: filterSyncDirective,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Queries the next page and replaces the current visible items.
  @override
  @_RootMethodAnnotation()
  Future<LovQueryResult<ID, ITEM>> queryNextPage() async {
    if (filterModel != null && filterModel!.lockAddMoreQuery) {
      return LovQueryResult<ID, ITEM>._();
    }
    return await __queryInternal(
      methodName: 'queryNextPage',
      qryMethod: BlockQryMethodName.queryNextPage,
      filterPatch: null,
      specifiedPageable: null,
      listUpdateStrategy: ListUpdateStrategy.replace,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Queries the previous page and replaces the current visible items.
  @override
  @_RootMethodAnnotation()
  Future<LovQueryResult<ID, ITEM>> queryPreviousPage() async {
    if (filterModel != null && filterModel!.lockAddMoreQuery) {
      return LovQueryResult<ID, ITEM>._();
    }
    return await __queryInternal(
      methodName: 'queryPreviousPage',
      qryMethod: BlockQryMethodName.queryPreviousPage,
      filterPatch: null,
      specifiedPageable: null,
      listUpdateStrategy: ListUpdateStrategy.replace,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Queries the next page and merges/appends items to the current list.
  @override
  @_RootMethodAnnotation()
  Future<LovQueryResult<ID, ITEM>> queryMore() async {
    if (filterModel != null && filterModel!.lockAddMoreQuery) {
      return LovQueryResult<ID, ITEM>._();
    }
    return await __queryInternal(
      methodName: 'queryMore',
      qryMethod: BlockQryMethodName.queryMore,
      filterPatch: null,
      specifiedPageable: null,
      listUpdateStrategy: ListUpdateStrategy.merge,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  Future<LovQueryResult<ID, ITEM>> __queryInternal({
    required String methodName,
    required BlockQryMethodName qryMethod,
    required FilterPatch? filterPatch,
    required Pageable? specifiedPageable,
    required ListUpdateStrategy listUpdateStrategy,
    FilterSyncDirective filterSyncDirective = FilterSyncDirective.useCommitted,
  }) async {
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: methodName,
      parameters: {
        "filterPatch": filterPatch,
        "pageable": specifiedPageable,
      },
      isLibMethod: true,
    );

    final LovQueryPrecheckResult precheckResult = __checkBeforeQuery(
      checkBusy: true,
      checkAllow: true,
      qryMethod: qryMethod,
      specifiedPageable: specifiedPageable,
    );

    if (!precheckResult.actionable.yes) {
      _addErrorLogActionable(
        executionTrace: executionTrace,
        traceStepCodeId: "#151100",
        prefixShortDesc: '__checkBeforeQuery()',
        module: shelf,
        actionableFalse: precheckResult.actionable,
        showErrSnackBar: true,
        tipDocument: null,
      );
      return LovQueryResult<ID, ITEM>._precheckFail(
        precheck: precheckResult.actionable.errCode!,
      );
    }

    // Apply sync directive only after precheck succeeds so rejected queries
    // never overwrite committed criteria or roll back draft edits.
    if (filterModel != null && qryMethod == BlockQryMethodName.query) {
      filterModel!._applyFilterSyncDirective(
        filterSyncDirective: filterSyncDirective,
        filterPatch: filterPatch,
      );
    }

    final _XShelfLovQuery xShelf = _XShelfLovQuery(
      lovModel: this,
      filterPatch: filterPatch,
      pageable: precheckResult.applyPageable,
      listUpdateStrategy: listUpdateStrategy,
    );

    final XLovModel<ID, ITEM> thisXLovModel =
        xShelf.findXLovModelByName(name) as XLovModel<ID, ITEM>;

    final LovQueryIntent<ID, ITEM> executionIntent =
        thisXLovModel._createAndSetLovExecutionIntentQuery(
      isQueryMoreFlow: precheckResult.isQueryMoreFlow,
    );

    FlutterArtist._rootQueue._addXRootQueueItem(xRootQueueItem: xShelf);
    await FlutterArtist.executor._executeExecutionUnitQueue();
    return executionIntent.result;
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Clears all items and transitions the LOV to [LovDataStateLoadedFresh]
  /// without calling [performQuery].
  @nonVirtual
  @_RootMethodAnnotation()
  Future<void> queryEmpty({
    FilterPatch? filterPatch,
    FilterSyncDirective filterSyncDirective = FilterSyncDirective.useCommitted,
  }) async {
    if (filterModel != null && filterModel!.lockAddMoreQuery) {
      return;
    }
    if (FlutterArtist.isQueryLocked) {
      return;
    }
    FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "queryEmpty",
      parameters: {
        "filterPatch": filterPatch,
        "filterSyncDirective": filterSyncDirective,
      },
      isLibMethod: true,
    );

    if (filterModel != null) {
      filterModel!._applyFilterSyncDirective(
        filterSyncDirective: filterSyncDirective,
        filterPatch: filterPatch,
      );
      _filterCriteriaSnapshot = filterModel!._committedFilterCriteriaSnapshot;
    } else {
      _filterCriteriaSnapshot =
          _registeredOrDefaultFilterModel._committedFilterCriteriaSnapshot;
    }
    _items.clear();
    _highlightedItem = null;
    _lastQueryResult = null;
    _lastQueryResultState = ActionResultState.success;
    _lastQueryType = QueryType.emptyQuery;
    _paginationInfo = PaginationInfo.empty();
    _pageable = _initialPageable?.copy();
    _dataState = const LovDataStateLoadedFresh();
    _refreshViews();
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Clears cached items and resets the LOV back to [LovDataStatePending.initial].
  @_RootMethodAnnotation()
  Future<void> clearItems({bool clearSelection = true}) async {
    if (FlutterArtist.isActionLocked) {
      return;
    }
    _items.clear();
    _highlightedItem = null;
    if (clearSelection) {
      _selectedItems.clear();
    }
    _lastQueryResult = null;
    _lastQueryResultState = null;
    _lastQueryType = QueryType.realQuery;
    _paginationInfo = PaginationInfo.empty();
    _pageable = _initialPageable?.copy();
    _dataState = const LovDataStatePending.initial();
    _refreshViews();
  }

  // ***************************************************************************
  // *** EXECUTION UNIT HANDLERS (CALLED BY _Executor) *************************
  // ***************************************************************************

  Future<void> _unitQuery({
    required ExecutionTrace executionTrace,
    required ExecutionUnitType executionUnitType,
    required XLovModel<ID, ITEM> thisXLovModel,
    required LovQueryIntent<ID, ITEM> executionIntent,
  }) async {
    __assertThisXLovModel(thisXLovModel);

    thisXLovModel._setQueriedTrue();
    thisXLovModel._createAndSetLovExecutionIntentDone(lastIntentInfo: "Query");
    thisXLovModel.resetExecutionHints();

    executionTrace.addInfo(
      codeId: "#152000",
      shortDesc:
          "${debugObjHtml(this)} -> Begin ${executionUnitType.asDebugExecutionUnit()}.",
    );

    final LovQueryResult<ID, ITEM> executionResult =
        executionIntent.resultWrapper._setResult(
      LovQueryResult<ID, ITEM>._(),
      objectCaller: this,
      methodName: '_unitQuery',
    );

    // 1. Validate committed FilterCriteriaSnapshot from owned FilterModel.
    final FilterModel fm = thisXLovModel.xFilterModel.filterModel;
    final FilterCriteriaSnapshot<FILTER_CRITERIA>?
        committedFilterCriteriaSnapshot = fm._committedFilterCriteriaSnapshot
            as FilterCriteriaSnapshot<FILTER_CRITERIA>?;

    if (committedFilterCriteriaSnapshot == null ||
        committedFilterCriteriaSnapshot.isError) {
      executionTrace.addInfo(
        codeId: "#152060",
        shortDesc:
            "Error in FilterModel of ${debugObjHtml(this)}, keep LOV data state.",
      );
      executionResult._setFilterError();
      _lastQueryResultState = ActionResultState.fail;
      return;
    }

    committedFilterCriteriaSnapshot
        as FilterCriteriaSnapshotSuccess<FILTER_CRITERIA>;

    final QueryType queryType = thisXLovModel.queryType;
    final Pageable? willBeUsedPageable =
        thisXLovModel.getWillBeUsedPageable(queryType);
    final ListUpdateStrategy updateStrategy =
        thisXLovModel.listUpdateStrategy ?? ListUpdateStrategy.replace;

    // 2. Handle emptyQuery mode without hitting performQuery().
    if (queryType == QueryType.emptyQuery) {
      _lastQueryType = QueryType.emptyQuery;
      _filterCriteriaSnapshot = committedFilterCriteriaSnapshot;
      _items.clear();
      _highlightedItem = null;
      _lastQueryResult = null;
      _lastQueryResultState = ActionResultState.success;
      _paginationInfo = PaginationInfo.empty();
      _pageable = willBeUsedPageable?.copy();
      _dataState = const LovDataStateLoadedFresh();
      _refreshViews();
      return;
    }

    // 2B. Contradiction short-circuit (EmptyConditionPolicy.alwaysFalse).
    if (committedFilterCriteriaSnapshot.filterCriteria.isContradiction) {
      executionTrace.addInfo(
        codeId: "#152080",
        shortDesc:
            "FilterCriteria evaluated to contradiction (FALSE) -> Skip performQuery() and resolve empty LOV dataset.",
      );
      _lastQueryType = QueryType.realQuery;
      _filterCriteriaSnapshot = committedFilterCriteriaSnapshot;
      _items.clear();
      _highlightedItem = null;
      _lastQueryResult = null;
      _lastQueryResultState = ActionResultState.success;
      _paginationInfo = PaginationInfo.empty();
      _pageable = willBeUsedPageable?.copy();
      _dataState = const LovDataStateLoadedFresh();
      _refreshViews();
      return;
    }

    // 3. Execute remote performQuery().
    _lastQueryType = QueryType.realQuery;
    __isQuerying = true;
    _refreshViews();

    try {
      final SortableCriteria sortableCriteria = _serverSideSortModel != null
          ? _serverSideSortModel!.sortableCriteria
          : SortableCriteria._empty();

      executionTrace.addControllableCall(
        codeId: "#152100",
        caller: this,
        methodName: 'performQuery',
        suffixShortDesc: '',
        parameters: {
          "filterCriteria": committedFilterCriteriaSnapshot.criteriaOrNull,
          "sortableCriteria": sortableCriteria,
          "pageable": willBeUsedPageable,
        },
      );

      final ApiResult<PageData<ITEM>?> apiResult = await performQuery(
        filterCriteria: committedFilterCriteriaSnapshot.filterCriteria,
        sortableCriteria: sortableCriteria,
        pageable: willBeUsedPageable,
      );
      apiResult.throwIfError();

      final PageData<ITEM>? pageData = apiResult.data;
      final List<ITEM> fetchedItems = pageData?.items ?? const [];

      final bool isPageChanged =
          config.nativeQueryMode == BlockNativeQueryMode.pageableQuery &&
              updateStrategy == ListUpdateStrategy.replace &&
              willBeUsedPageable != null &&
              _pageable != null &&
              willBeUsedPageable.page != _pageable!.page;

      if (isPageChanged && !config.preserveSelectionAcrossPages) {
        _selectedItems.clear();
      }

      if (updateStrategy == ListUpdateStrategy.merge) {
        FaItemsUtils.insertOrReplaceItemsInList(
          items: fetchedItems,
          targetList: _items,
          getItemId: _getItemIdInternal,
        );
      } else {
        _items
          ..clear()
          ..addAll(fetchedItems);
      }

      if (config.clientSideSortStrategy == SortStrategy.modelBased &&
          _clientSideSortModel != null) {
        _items.sort((a, b) => _clientSideSortModel._compare(a, b));
      }

      _reconcileHighlightedItemAfterItemsChanged();

      _filterCriteriaSnapshot = committedFilterCriteriaSnapshot;
      _lastQueryResult = pageData;
      _lastQueryResultState = ActionResultState.success;
      _pageable = willBeUsedPageable?.copy();
      _paginationInfo = pageData?.paginationInfo ?? PaginationInfo.empty();
      _dataState = const LovDataStateLoadedFresh();
    } catch (e, stackTrace) {
      _lastQueryResultState = ActionResultState.fail;
      final ErrorInfo errorInfo = _handleError(
        module: shelf,
        methodName: 'performQuery',
        error: e,
        stackTrace: stackTrace,
        showSnackBar: true,
        tipDocument: null,
      );
      executionResult._setErrorInfo(errorInfo: errorInfo);

      // TODO(verify lov_data_state.dart): assign LovModelErrorInfo to _dataState
      // (pending/failed if _items.isEmpty, else loadedStale with errorInfo)
      // so `lovErrorInfo` and `hasError` reflect performQuery() failures.
    } finally {
      __isQuerying = false;
      _refreshViews();
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  Future<void> _unitClearItems({
    required ExecutionTrace executionTrace,
    required ExecutionUnitType executionUnitType,
    required XLovModel<ID, ITEM> thisXLovModel,
    required LovClearItemsIntent<ID, ITEM> executionIntent,
  }) async {
    __assertThisXLovModel(thisXLovModel);

    thisXLovModel._createAndSetLovExecutionIntentDone(
      lastIntentInfo: "Clear Items",
    );

    executionIntent.resultWrapper._setResult(
      LovClearItemsResult<ID, ITEM>(),
      objectCaller: this,
      methodName: '_unitClearItems',
    );

    _items.clear();
    _highlightedItem = null;
    _selectedItems.clear();
    _lastQueryResult = null;
    _lastQueryResultState = null;
    _lastQueryType = QueryType.realQuery;
    _paginationInfo = PaginationInfo.empty();
    _pageable = _initialPageable?.copy();
    _dataState = const LovDataStatePending.initial();
    _refreshViews();
  }

  /// Preserves [_highlightedItem] across queries by matching its [ID] in the
  /// refreshed [_items] list, clearing it only if no longer present.
  void _reconcileHighlightedItemAfterItemsChanged() {
    if (_highlightedItem == null) {
      return;
    }
    _highlightedItem = findItemSameIdWith(item: _highlightedItem!);
  }

  void __assertThisXLovModel(XLovModel thisXLovModel) {
    if (thisXLovModel.lovModel != this || thisXLovModel.name != name) {
      throw StateError(
        "Error Assert xLovModel: ${thisXLovModel.lovModel} - $this",
      );
    }
  }

  // ***************************************************************************
  // *** ITEM ACCESS & PAGINATION GETTERS **************************************
  // ***************************************************************************

  /// Returns a copied list of loaded items.
  @override
  List<ITEM> get items => [..._items];

  @override
  List<ID> get itemIds => _items.map((item) => item.id).toList();

  @override
  int get itemCount => _items.length;

  @override
  bool get isEmpty => _items.isEmpty;

  @override
  bool get isNotEmpty => _items.isNotEmpty;

  @override
  ITEM? get firstItem => _items.firstOrNull;

  @override
  ITEM? get lastItem => _items.lastOrNull;

  @override
  BlockNativeQueryMode get nativeQueryMode => config.nativeQueryMode;

  @override
  Pageable? get pageable => _pageable;

  @override
  Pageable? get nextPageable {
    if (_lastQueryType == QueryType.emptyQuery) {
      return _initialPageable;
    }
    return _pageable?.next();
  }

  @override
  PaginationInfo? get paginationInfo => PaginationInfo.copy(_paginationInfo);

  @override
  ITEM? findItemByIndex(int index) {
    if (index < 0 || index >= _items.length) {
      return null;
    }
    return _items[index];
  }

  @override
  ITEM? findItemById(ID itemId) {
    return FaItemsUtils.findItemInListById(
      id: itemId,
      targetList: _items,
      getItemId: _getItemIdInternal,
    );
  }

  @override
  ITEM? findItemSameIdWith({required ITEM item}) {
    return findItemById(_getItemIdInternal(item));
  }

  @override
  bool containsItem(ITEM item) {
    return FaItemsUtils.isListContainItem(
      targetList: _items,
      item: item,
      getItemId: _getItemIdInternal,
    );
  }

  @override
  bool isSame({required ITEM? item1, required ITEM? item2}) {
    if (item1 == null && item2 == null) {
      return true;
    }
    if (item1 != null && item2 != null) {
      return _getItemIdInternal(item1) == _getItemIdInternal(item2);
    }
    return false;
  }

  // ***************************************************************************
  // *** HIGHLIGHTED ITEM API (KEYBOARD / CURSOR NAVIGATION) *******************
  // ***************************************************************************

  /// The item currently highlighted by keyboard or pointer navigation in [LovView].
  ITEM? get highlightedItem => _highlightedItem;

  /// ID of the currently highlighted item, if any.
  ID? get highlightedItemId => _highlightedItem?.id;

  /// Zero-based index of [_highlightedItem] within [items], or `-1` if none.
  int get highlightedItemIndex {
    if (_highlightedItem == null) {
      return -1;
    }
    return _items.indexWhere(
      (item) => isSame(item1: item, item2: _highlightedItem),
    );
  }

  bool isHighlightedItem(ITEM item) {
    return _highlightedItem != null &&
        isSame(item1: _highlightedItem, item2: item);
  }

  bool isHighlightedIndex(int index) {
    final ITEM? item = findItemByIndex(index);
    if (item == null) {
      return false;
    }
    return isHighlightedItem(item);
  }

  /// Sets [_highlightedItem] and refreshes only [LovView] content views.
  void setHighlightedItem(ITEM? item, {bool refresh = true}) {
    if (isSame(item1: _highlightedItem, item2: item) &&
        identical(_highlightedItem, item)) {
      return;
    }
    _highlightedItem = item;
    if (refresh) {
      ui.refreshContentViews(force: true);
    }
  }

  /// Highlights the item at [index] if within bounds.
  void setHighlightedIndex(int index, {bool refresh = true}) {
    final ITEM? item = findItemByIndex(index);
    setHighlightedItem(item, refresh: refresh);
  }

  /// Moves the highlight cursor down by one item (or to the first item if none).
  bool highlightNextItem({bool refresh = true}) {
    if (_items.isEmpty) {
      return false;
    }
    final int currentIndex = highlightedItemIndex;
    final int targetIndex =
        currentIndex < 0 ? 0 : (currentIndex + 1).clamp(0, _items.length - 1);
    setHighlightedItem(_items[targetIndex], refresh: refresh);
    return true;
  }

  /// Moves the highlight cursor up by one item (or to the last item if none).
  bool highlightPreviousItem({bool refresh = true}) {
    if (_items.isEmpty) {
      return false;
    }
    final int currentIndex = highlightedItemIndex;
    final int targetIndex = currentIndex < 0
        ? _items.length - 1
        : (currentIndex - 1).clamp(0, _items.length - 1);
    setHighlightedItem(_items[targetIndex], refresh: refresh);
    return true;
  }

  /// Moves the highlight cursor to the first item in [items].
  bool highlightFirstItem({bool refresh = true}) {
    if (_items.isEmpty) {
      return false;
    }
    setHighlightedItem(_items.first, refresh: refresh);
    return true;
  }

  /// Moves the highlight cursor to the last item in [items].
  bool highlightLastItem({bool refresh = true}) {
    if (_items.isEmpty) {
      return false;
    }
    setHighlightedItem(_items.last, refresh: refresh);
    return true;
  }

  // ***************************************************************************
  // *** SELECTION API (SINGLE & MULTI-SELECTION) ******************************
  // ***************************************************************************

  /// Returns an unmodifiable view of currently selected items.
  List<ITEM> get selectedItems => List.unmodifiable(_selectedItems);

  /// Returns IDs of currently selected items.
  List<ID> get selectedItemIds =>
      _selectedItems.map((item) => item.id).toList();

  /// Convenience getter for single-selection mode (returns the first selected item).
  ITEM? get selectedItem => _selectedItems.firstOrNull;

  /// Convenience getter for single-selection mode (returns the first selected item ID).
  ID? get selectedItemId => selectedItem?.id;

  bool get hasSelection => _selectedItems.isNotEmpty;

  int get selectedCount => _selectedItems.length;

  bool isSelectedItem(ITEM item) {
    return FaItemsUtils.isListContainItem(
      targetList: _selectedItems,
      item: item,
      getItemId: _getItemIdInternal,
    );
  }

  bool isSelectedIndex(int index) {
    final ITEM? item = findItemByIndex(index);
    if (item == null) {
      return false;
    }
    return isSelectedItem(item);
  }

  /// Initializes the selection state before opening the LOV dialog
  /// (e.g., pre-selecting values currently held by a Form field).
  void initSelection(Iterable<ITEM> initialItems) {
    _selectedItems.clear();
    if (initialItems.isEmpty) {
      _highlightedItem = null;
      _refreshViews();
      return;
    }
    if (selectionMode == LovSelectionMode.single) {
      _selectedItems.add(initialItems.first);
    } else {
      FaItemsUtils.insertOrReplaceItemsInList(
        items: initialItems.toList(),
        targetList: _selectedItems,
        getItemId: _getItemIdInternal,
      );
    }
    _highlightedItem = _selectedItems.firstOrNull;
    _refreshViews();
  }

  /// Selects or deselects [item] according to [selectionMode].
  void setSelectedItem(ITEM item, {required bool selected}) {
    if (selected) {
      if (selectionMode == LovSelectionMode.single) {
        _selectedItems
          ..clear()
          ..add(item);
      } else {
        FaItemsUtils.insertOrReplaceItemInList(
          item: item,
          targetList: _selectedItems,
          getItemId: _getItemIdInternal,
        );
      }
    } else {
      FaItemsUtils.removeItemFromList(
        removeItem: item,
        targetList: _selectedItems,
        getItemId: _getItemIdInternal,
      );
    }
    _refreshViews();
  }

  /// Toggles selection of [item] according to [selectionMode].
  void toggleSelectItem(ITEM item) {
    final bool currentlySelected = isSelectedItem(item);
    setSelectedItem(item, selected: !currentlySelected);
  }

  /// Replaces the current selection with [items].
  /// In [LovSelectionMode.single], only the first item (if any) is kept.
  void setSelectedItems(List<ITEM> items) {
    _selectedItems.clear();
    if (items.isNotEmpty) {
      if (selectionMode == LovSelectionMode.single) {
        _selectedItems.add(items.first);
      } else {
        FaItemsUtils.insertOrReplaceItemsInList(
          items: items,
          targetList: _selectedItems,
          getItemId: _getItemIdInternal,
        );
      }
    }
    _refreshViews();
  }

  /// Selects all currently loaded items (no-op in [LovSelectionMode.single]).
  void selectAllItems() {
    if (selectionMode != LovSelectionMode.multiple) {
      return;
    }
    FaItemsUtils.insertOrReplaceItemsInList(
      items: _items,
      targetList: _selectedItems,
      getItemId: _getItemIdInternal,
    );
    _refreshViews();
  }

  /// Clears all selected items.
  void clearSelection() {
    if (_selectedItems.isEmpty) {
      return;
    }
    _selectedItems.clear();
    _refreshViews();
  }

  // ***************************************************************************
  // *** SORTING ***************************************************************
  // ***************************************************************************

  @override
  void clientSideSort({required bool refresh}) {
    if (config.clientSideSortStrategy == SortStrategy.modelBased &&
        _clientSideSortModel != null) {
      _items.sort((a, b) => _clientSideSortModel._compare(a, b));
      _reconcileHighlightedItemAfterItemsChanged();
      if (refresh) {
        _refreshViews();
      }
    }
  }

  // ***************************************************************************
  // *** BUSINESS RULES & PRECHECKS ********************************************
  // ***************************************************************************

  /// Override to restrict querying this LOV based on application business rules.
  @override
  bool isQueryAllowed() => true;

  @_IsAllowPrivateMethodAnnotation()
  CheckAllowResult _checkQueryAllowed() {
    try {
      final bool allow = isQueryAllowed();
      return allow ? CheckAllowResult.allowed() : CheckAllowResult.notAllowed();
    } catch (e, stackTrace) {
      return CheckAllowResult.error(
        errorInfo: ErrorInfo.fromError(error: e, stackTrace: stackTrace),
      );
    }
  }

  // ***************************************************************************
  // *** DIAGNOSTICS & DEBUG INSPECTORS ****************************************
  // ***************************************************************************

  @_RootMethodAnnotation()
  Future<void> showLovErrorViewerDialog(BuildContext context) async {
    if (!hasError) {
      return;
    }
    // TODO: Show dedicated LovErrorViewerDialog or reuse ErrorViewerDialog.
    final ErrorInfo? errorInfo = filterErrorInfo;
    if (errorInfo != null) {
      await ErrorViewerDialog.show(
        context: context,
        errorInfo: errorInfo,
      );
    }
  }

  @_PrecheckMethod()
  Actionable<ShowFilterModelInspectorPrecheck>
      checkBeforeShowFilterModelInspector() {
    return ownedOrDefaultFilterModel.checkBeforeShowFilterModelInspector();
  }

  @override
  @_RootMethodAnnotation()
  Future<Actionable<ShowFilterModelInspectorPrecheck>>
      showDebugFilterModelInspector({
    bool showErrorSnackBar = true,
  }) async {
    return await ownedOrDefaultFilterModel.showDebugFilterModelInspector(
      locationInfo: getClassNameWithoutGenerics(this),
      showErrorSnackBar: showErrorSnackBar,
    );
  }

  @_PrecheckMethod()
  Actionable<ShowFilterCriteriaInspectorPrecheck>
      checkBeforeShowFilterCriteriaInspector() {
    return ownedOrDefaultFilterModel.checkBeforeShowFilterCriteriaInspector();
  }

  @override
  @_RootMethodAnnotation()
  Future<Actionable<ShowFilterCriteriaInspectorPrecheck>>
      showDebugFilterCriteriaInspector({
    bool showErrorSnackBar = true,
  }) async {
    return await ownedOrDefaultFilterModel.showDebugFilterCriteriaInspector(
      locationInfo: getClassNameWithoutGenerics(this),
      showErrorSnackBar: showErrorSnackBar,
    );
  }

  // ***************************************************************************
  // *** INTERNAL HELPERS ******************************************************
  // ***************************************************************************

  void _refreshViews() {
    ui.refreshAllViews();
  }
}
