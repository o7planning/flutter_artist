part of '../core.dart';

///
/// Block example:
/// ```dart
/// class EmployeeBlock
///       extends Block<int, EmployeeInfo, EmployeeData,
///                     EmptyFilerInput, EmptyFilterCriteria,
///                     EmptyFormPatch, AdditionalFormRelatedData> {
///
/// }
/// ```
/// [ID] is Id Type of Item. For Example: [int].
///
/// [ITEM] is item. For example:
/// ```dart
/// class EmployeeInfo {
///     int id;
///     String name;
///     ...
/// }
/// ```
///
/// [ITEM_DETAIL]: Item Detail.
/// You need to implement [convertItemDetailToItem] method to convert Item-Detail to Item.
/// ```dart
///  class EmployeeData  {
///     int id;
///     String name;
///     String email;
///     String phoneNumber;
/// }
///
/// class EmployeeBlock extends Block<...> {
///
///     EmployeeInfo convertItemDetailToItem({EmployeeData itemDetail}) {
///       return EmployeeInfo(itemDetail.id, itemDetail.name);
///     }
/// }
/// ```
///
/// [FILTER_PATCH]: Additional data to create or modify [FilterModel].
/// ```
/// class EmployeeFilterPatch extends FilterPatch {
///    String? searchText,
///    int? departmentId;
/// }
/// ```
///
/// [FILTER_CRITERIA]: These are the criteria for filtering the this.data.
///
/// When the [Block.query] or [Scalar.query] method is called,
/// this [FilterCriteria] is created automatically by the [FilterModel]
/// via the [FilterModel.createNewFilterCriteria] method
/// and passed to the [Block.performQuery] or [Scalar.performQuery] method.
/// ```
/// class EmployeeFilterCriteria extends FilterCriteria {
///    String? searchText,
///    DepartmentInfo? department;
/// }
/// ```
///
/// [FORM_PATCH]: Form data are used to create a record in the Form.
/// For example: Create an employee with the specified name,...
/// ```
/// class EmployeeFormPatch extends FormPatch {
///    String? name;
/// }
/// ```
///
abstract class Block<
        ID extends Comparable,
        ITEM extends Identifiable<ID>,
        ITEM_DETAIL extends Identifiable<ID>,
        FILTER_PATCH extends FilterPatch, // EmptyFilterPatch
        FILTER_CRITERIA extends FilterCriteria, // EmptyFilterCriteria
        CREATION_PRESET extends CreationPreset, // EmptyCreationPreset
        FORM_PATCH extends FormPatch // EmptyFormPatch
        > extends _Core
    implements
        DatasetModel<ID, ITEM>,
        PrimaryFeatureModel,
        FormHost,
        MnemonicScope,
        ClassDefViewable {
  @override
  Map<String, Type> getGenericsInfoMap() {
    return {
      "ID": ID,
      "ITEM": ITEM,
      "ITEM_DETAIL": ITEM_DETAIL,
      "FILTER_PATCH": FILTER_PATCH,
      "FILTER_CRITERIA": FILTER_CRITERIA,
      "CREATION_PRESET": CREATION_PRESET,
      "FORM_PATCH": FORM_PATCH
    };
  }

  @override
  late final Shelf shelf;

  @override
  Shelf get module => shelf;

  @override
  Block<
      ID, //
      ITEM,
      ITEM_DETAIL,
      FILTER_PATCH,
      FILTER_CRITERIA,
      CREATION_PRESET,
      FORM_PATCH> get primaryModel => this;

  bool __isQuerying = false;

  @override
  bool get isQuerying => __isQuerying;

  bool __isSaving = false;

  bool get isSaving => __isSaving;

  bool __isDeleting = false;

  bool get isDeleting => __isDeleting;

  late final _BlockDebugInfo<ID> debug = _BlockDebugInfo<ID>(block: this);

  final BlockConfig config;

  final BlockEffectiveConfig effectiveConfig;

  // TODO: LOGIC-01
  final bool _alwaysTrySelectAnItemAsCurrent = true;

  bool get alwaysTrySelectAnItemAsCurrent => _alwaysTrySelectAnItemAsCurrent;

  ///
  /// Block name. It is unique in a Shelf.
  ///
  @override
  final String name;

  String get _shortPathName {
    return "${shelf.name} > $name";
  }

  String get pathInfo {
    return "block > ${shelf.name} > $name";
  }

  @override
  final String? description;

  ///
  /// FilterModel Name registered in [Shelf.defineShelfStructure()] method.
  ///
  final String? registeredFilterModelName;

  ///
  /// This field is not null.
  /// If this block does not declare a [FilterModel], it will have the default [FilterModel].
  ///
  late final FilterModel<FILTER_PATCH, FILTER_CRITERIA>
      _registeredOrDefaultFilterModel;

  ///
  /// This field is not null.
  /// If this block does not declare a [FilterModel], it will have the default [FilterModel].
  ///
  FilterModel<FILTER_PATCH, FILTER_CRITERIA>
      get registeredOrDefaultFilterModel => _registeredOrDefaultFilterModel;

  ///
  /// Returns a FilterModel declared in the [Shelf.defineShelfStructure()] method.
  /// The return value may be null.
  ///
  @override
  FilterModel<FILTER_PATCH, FILTER_CRITERIA>? get filterModel {
    if (_registeredOrDefaultFilterModel is _DefaultFilterModel) {
      return null;
    } else {
      return _registeredOrDefaultFilterModel;
    }
  }

  late final Block? parent;

  String? get parentBlockName => parent?.name;

  bool get isRoot => parent == null;

  Block get rootBlock {
    if (parent == null) {
      return this;
    }
    return parent!.rootBlock;
  }

  bool isSameWith(Block other) {
    if (shelf.name != other.shelf.name) {
      return false;
    }
    if (name == other.name) {
      return true;
    }
    return false;
  }

  bool isAncestorOf(Block other) {
    if (shelf.name != other.shelf.name) {
      return false;
    }
    if (name == other.name) {
      return false;
    }
    Block b = other;
    while (true) {
      Block? p = b.parent;
      if (p == null) {
        return false;
      }
      if (p.name == name) {
        return true;
      }
      b = p;
    }
  }

  bool isDescendantOf(Block other) {
    return other.isAncestorOf(this);
  }

  @override
  BlockFormModel<
          ID, //
          ITEM_DETAIL,
          CREATION_PRESET,
          FORM_PATCH,
          FormOutput,
          AdditionalFormRelatedData>?
      get formModel => blockCurrentItemModel.formModel;

  late final BlockCurrentItemModel<
      ID, //
      ITEM,
      ITEM_DETAIL,
      FILTER_PATCH,
      FILTER_CRITERIA,
      CREATION_PRESET,
      FORM_PATCH> blockCurrentItemModel;

  final List<Block> _childBlocks;

  List<Block> get childBlocks => List.unmodifiable(_childBlocks);

  List<Block> get descendantBlocks {
    List<Block> ret = [];
    for (Block childBlock in _childBlocks) {
      ret.add(childBlock);
      ret.addAll(childBlock.descendantBlocks);
    }
    return ret;
  }

  List<Block> get descendantBlocksWithSameFilterModel {
    if (filterModel == null) {
      return [];
    }
    List<Block> ret = [];
    for (Block childBlock in _childBlocks) {
      if (childBlock.filterModel != null) {
        if (filterModel!.name == childBlock.filterModel!.name) {
          ret.add(childBlock);
        }
      }
      ret.addAll(childBlock.descendantBlocksWithSameFilterModel);
    }
    return ret;
  }

  List<Block> get ancestorBlocks {
    return ascendingAncestorBlocks.reversed.toList();
  }

  ///
  /// Ancestor Blocks + this Block + descendant Blocks.
  ///
  List<Block> get lineageBlocks {
    return <Block>[...ancestorBlocks, this, ...descendantBlocks];
  }

  ///
  /// Ascending ancestor blocks.
  ///
  List<Block> get ascendingAncestorBlocks {
    List<Block> list = [];
    Block blk = this;
    while (true) {
      Block? p = blk.parent;
      if (p == null) {
        break;
      }
      list.add(p);
      blk = p;
    }
    return list;
  }

  ///
  /// Descending ancestor blocks.
  ///
  List<Block> get descendingAncestorBlocks {
    return ascendingAncestorBlocks.reversed.toList();
  }

  QueryType _lastQueryType = QueryType.realQuery;

  late final _blockData = _BlockData<
      ID, //
      ITEM,
      ITEM_DETAIL,
      FILTER_PATCH,
      FILTER_CRITERIA,
      CREATION_PRESET,
      FORM_PATCH>._(
    block: this,
    pageable: config.pageable,
    nativeQueryMode: effectiveConfig.nativeQueryMode,
  );

  /// Indicates whether the block or its underlying filter model currently has an active error.
  @override
  bool get hasError {
    return blockErrorInfo != null || filterErrorInfo != null;
  }

  /// Resolves the active [BlockErrorInfo] attached to this block, if any.
  BlockErrorInfo? get blockErrorInfo {
    return switch (dataState) {
      BlockDataStatePending(:final errorInfo?) => errorInfo,
      BlockDataStateLoadedStale(:final errorInfo?) => errorInfo,
      _ => null,
    };
  }

  ErrorInfo? get filterErrorInfo {
    return filterModel?.errorInfo;
  }

  late final ui = _BlockUiComponents(block: this);

  // ***************************************************************************
  // *** DATA STATE ************************************************************
  // ***************************************************************************

  ///
  /// ```dart
  /// if(thisBlock.lastQueryResult == null) {
  ///   ...
  /// } else if(thisBlock.lastQueryResult is YourType) {
  ///   ...
  /// } else {
  ///   // Empty PageData<I>.
  ///   // Occurs if there is no "Item" currently selected on the parent Block
  ///   // or this Block was previously in Lazy Query State.
  /// }
  /// ```
  ///
  @override
  PageData<ITEM>? get lastQueryResult => _blockData._lastQueryResult;

  @override
  ActionResultState? get lastQueryResultState =>
      _blockData._lastQueryResultState;

  @override
  BlockDataState get dataState => _blockData._blockDataState;

  BlockItemDataState get blockItemDataState => blockCurrentItemModel.dataState;

  /// Does the FilterPanel contain uncommitted draft criteria that differs
  /// from the currently applied dataset criteria?
  bool get hasUnappliedFilter =>
      filterModel != null &&
      filterModel!.committedFilterCriteria != filterCriteria;

  // nearestAncestorNonNoneDataState?
  BlockDataState get ancestralNonNoneDataState {
    if (parent == null) {
      return BlockDataStateLoadedFresh();
    }
    if (parent!.dataState is BlockDataStateNone) {
      return parent!.dataState;
    }
    return parent!.ancestralNonNoneDataState;
  }

  BlockFormMode? get formMode {
    if (formModel == null) {
      return null;
    }
    return formModel!.formMode;
  }

  late final SortModel<ITEM>? _clientSideSortModel;

  late final SortModel<ITEM>? _serverSideSortModel;

  @override
  SortModel<ITEM>? get clientSideSortModel => _clientSideSortModel;

  @override
  SortModel<ITEM>? get serverSideSortModel => _serverSideSortModel;

  @override
  FILTER_CRITERIA? get filterCriteria =>
      _blockData._filterCriteriaSnapshot?.criteriaOrNull;

  FilterCriteriaSnapshot<FILTER_CRITERIA>? get debugFilterCriteriaSnapshot =>
      _blockData._filterCriteriaSnapshot;

  ///
  /// return a copied list of items.
  ///
  @override
  List<ITEM> get items {
    return [..._blockData._items];
  }

  @override
  List<ID> get itemIds {
    return items.map((item) => item.id).toList();
  }

  @override
  int get itemCount => _blockData._items.length;

  @override
  BlockNativeQueryMode get nativeQueryMode => _blockData._nativeQueryMode;

  @override
  Pageable? get pageable => _blockData._pageable;

  @override
  Pageable? get nextPageable {
    if (_lastQueryType == QueryType.emptyQuery) {
      return _blockData._initialPageable;
    }
    Pageable? p = _blockData._pageable;
    return p?.next();
  }

  @override
  PaginationInfo? get paginationInfo {
    return PaginationInfo.copy(_blockData._paginationInfo);
  }

  // ***************************************************************************
  // ***************************************************************************

  _BlockSyncSessionState<ID>? _blockSyncSessionState;

  _BlockSyncSessionState<ID>? get blockSyncSessionState =>
      _blockSyncSessionState;

  // ***************************************************************************

  void _resetBlockSyncSessionState({
    required ExecutionTrace? executionTrace,
  }) {
    _blockSyncSessionState = null;
  }

  // ***************************************************************************

  /// Manages dataset sync session instantiation, appends the received event info,
  /// records viewport synchronization strategies, and recalculates [dataState].
  void _updateBlockSyncSessionState({
    required ExecutionTrace executionTrace,
    required EventSourceType eventSourceType,
    required List<Type> mainDataTypes,
    required List<Type> extraDataTypes,
    required BlockViewportSyncStrategy? syncStrategyOnFullQueryMode,
    required BlockViewportSyncStrategy? syncStrategyOnPageableQueryMode,
    required List<ID> effectedItemIds,
    required bool requiresMaxSyncStrategy,
  }) {
    executionTrace.addNonControllableCall(
      codeId: "#086100",
      caller: this,
      methodName: "_updateBlockSyncSessionState",
      suffixShortDesc: "",
      parameters: {
        "eventSourceType": eventSourceType,
        "mainDataTypes": mainDataTypes,
        "extraDataTypes": extraDataTypes,
        "syncStrategyOnFullQueryMode": syncStrategyOnFullQueryMode,
        "syncStrategyOnPageableQueryMode": syncStrategyOnPageableQueryMode,
        "effectedItemIds": effectedItemIds,
        "requiresMaxSyncStrategy": requiresMaxSyncStrategy,
      },
    );

    // 1. Initialize or reset session if boundary constraints (filter criteria or parent context) shifted
    if (_blockSyncSessionState == null ||
        _blockSyncSessionState!.filterCriteria != filterCriteria ||
        _blockSyncSessionState!.parentBlockItemId != parent?.currentItemId) {
      executionTrace.addInfo(
        codeId: "#086200",
        shortDesc:
            "Create new ${debugObjHtml(_BlockSyncSessionState)} for ${debugObjHtml(this)}",
        parameters: {
          "parentItemId": parent?.currentItemId,
          "filterCriteria": filterCriteria,
        },
      );
      _blockSyncSessionState = _BlockSyncSessionState<ID>(
        block: this,
        parentItemId: parent?.currentItemId,
        filterCriteria: filterCriteria,
      );
    } else {
      executionTrace.addInfo(
        codeId: "#086300",
        shortDesc:
            "${debugObjHtml(this)} use the current ${debugObjHtml(_BlockSyncSessionState)}, no need to create.",
      );
    }

    executionTrace.addInfo(
      codeId: "#086400",
      shortDesc: "Added BlockReceivedEventInfo to dataset sync session",
      parameters: {
        "eventSourceType": eventSourceType,
        "requiresMaxSyncStrategy": requiresMaxSyncStrategy,
        "syncStrategyOnFullQueryMode": syncStrategyOnFullQueryMode,
        "syncStrategyOnPageableQueryMode": syncStrategyOnPageableQueryMode,
        "mainDataTypes": mainDataTypes,
        "extraDataTypes": extraDataTypes,
        "effectedItemIds": effectedItemIds,
      },
    );
    // 2. Append received event metadata and resolved viewport strategies into the session
    _blockSyncSessionState!._addReceivedEventInfo(
      eventSourceType: eventSourceType,
      requiresMaxSyncStrategy: requiresMaxSyncStrategy,
      syncStrategyOnFullQueryMode: syncStrategyOnFullQueryMode,
      syncStrategyOnPageableQueryMode: syncStrategyOnPageableQueryMode,
      mainDataTypes: mainDataTypes,
      extraDataTypes: extraDataTypes,
      effectedItemIds: effectedItemIds,
    );

    // 3. Recalculate BlockDataState upon incoming event invalidation
    final nextState = BlockDataStateUtils.calculateNewLazyDataState(
      currentBlockDataState: dataState,
      hasParentItem: parent == null || parent!.currentItem != null,
      isRootBlock: isRoot,
      parentItemChanged: false,
      filterCriteriaChanged: false,
      hasIncomingEvent: true,
    );

    if (nextState != dataState) {
      executionTrace.addInfo(
        codeId: "#086800",
        shortDesc:
            "Transitioned ${debugObjHtml(this)} dataState to ${debugObjHtml(nextState)} due to BlockSyncSession update",
      );

      _blockData._setBlockDataState(newBlockDataState: nextState);
    }
  }

  // ***************************************************************************

  bool _hasReactionBookmark() {
    return _blockSyncSessionState != null ||
        blockCurrentItemModel._blockItemSyncSessionState != null;
  }

  bool _isMatchBlockSyncSessionState(
      _BlockSyncSessionState? blockSyncSessionState) {
    if (blockSyncSessionState == null) {
      return false;
    }
    return blockSyncSessionState.parentBlockItemId ==
            parentBlockCurrentItemId &&
        blockSyncSessionState.filterCriteria == filterCriteria;
  }

  // ***************************************************************************
  // *** Constructor ***********************************************************
  // ***************************************************************************

  Block({
    required this.name,
    required this.description,
    required BlockConfig config,
    required String? filterModelName,
    required BlockFormModel<
            ID, //
            ITEM_DETAIL,
            CREATION_PRESET,
            FORM_PATCH,
            FormOutput,
            AdditionalFormRelatedData>?
        formModel,
    required List<Block>? childBlocks,
    SortModelBuilder<ITEM>? sortModelBuilder,
  })  : registeredFilterModelName = filterModelName,
        config = config.copy(),
        effectiveConfig = BlockEffectiveConfig._fromConfig(config),
        _childBlocks = childBlocks ?? [] {
    blockCurrentItemModel = BlockCurrentItemModel(
      block: this,
      formModel: formModel,
    );
    for (Block childBlock in _childBlocks) {
      childBlock.parent = this;
    }
    //
    _serverSideSortModel = sortModelBuilder?.createServerSideSortModel();
    _clientSideSortModel =
        config.clientSideSortStrategy != SortStrategy.modelBased
            ? null
            : sortModelBuilder?.createClientSideSortModel();
    _serverSideSortModel?.block = this;
    _clientSideSortModel?.block = this;
  }

  // ***************************************************************************

  XBlock<ID, ITEM, ITEM_DETAIL, FORM_PATCH> _createXBlock({
    required XFilterModel xFilterModel,
    required XBlockCurrentItemModel<ID, ITEM, ITEM_DETAIL, FORM_PATCH>
        xBlockCurrentItemModel,
  }) {
    return XBlock<ID, ITEM, ITEM_DETAIL, FORM_PATCH>._(
      block: this,
      xFilterModel: xFilterModel,
      xBlockCurrentItemModel: xBlockCurrentItemModel,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  Set<Type> getDeclaredMainDataTypes() {
    return {ITEM, ITEM_DETAIL};
  }

  Set<Type> getResolvedMainDataTypes() {
    Set<Type> types = getDeclaredMainDataTypes();
    return DataTypeEventUtils.getProjectionsDataTypes(types);
  }

  Set<Type> getDeclaredBroadcastDataTypes() {
    if (!effectiveConfig.eventBroadcastEnabled) {
      return {};
    }
    return {ITEM, ITEM_DETAIL, ...effectiveConfig.extraBroadcastEvents};
  }

  Set<Type> getDeclaredMainBroadcastDataTypes() {
    if (!effectiveConfig.eventBroadcastEnabled) {
      return {};
    }
    return getDeclaredMainDataTypes();
  }

  Set<Type> getDeclaredExtraBroadcastDataTypes() {
    if (!effectiveConfig.eventBroadcastEnabled) {
      return {};
    }
    return effectiveConfig.extraBroadcastEvents.toSet();
  }

  Set<Type> getResolvedBroadcastDataTypes() {
    if (!effectiveConfig.eventBroadcastEnabled) {
      return {};
    }
    return {
      ...getResolvedMainBroadcastDataTypes(),
      ...getResolvedExtraBroadcastDataTypes()
    };
  }

  Set<Type> getResolvedExtraBroadcastDataTypes() {
    if (!effectiveConfig.eventBroadcastEnabled) {
      return {};
    }
    final declaredTypes = getDeclaredExtraBroadcastDataTypes();
    return DataTypeEventUtils.getProjectionsDataTypes(declaredTypes);
  }

  Set<Type> getResolvedMainBroadcastDataTypes() {
    if (!effectiveConfig.eventBroadcastEnabled) {
      return {};
    }
    final mainTypes = getDeclaredMainBroadcastDataTypes();
    return DataTypeEventUtils.getProjectionsDataTypes(mainTypes);
  }

  Set<Type> getResolvedMainReactionDataTypes() {
    if (!effectiveConfig.eventReactionEnabled) {
      return {};
    }
    final mainTypes = getDeclaredMainDataTypes();
    return DataTypeEventUtils.getProjectionsDataTypes(mainTypes);
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Returns the data types explicitly declared in the configuration
  /// that this block should react to.
  Set<Type> getDeclaredReactionDataTypes({
    required BlockReactionTarget? target,
  }) {
    return effectiveConfig.reactions
        .where((reaction) => target == null || reaction.target == target)
        .map((r) => r.dataType)
        .toSet();
  }

  /// Resolves and returns all data types—including those within the same
  /// [ProjectionFamily]—that will actually trigger a reaction in this block.
  Set<Type> getResolvedReactionDataTypes({
    required BlockReactionTarget? target,
  }) {
    final declaredTypes = getDeclaredReactionDataTypes(target: target);
    return DataTypeEventUtils.getProjectionsDataTypes(declaredTypes);
  }

  // ***************************************************************************
  // ***************************************************************************

  bool isPendingOrStale({required bool requiresVisible}) {
    final bool visible = ui.hasVisibleViews(includeDescendants: true);
    if (requiresVisible) {
      if (!visible) {
        return false;
      }
    }
    return dataState.isPending || dataState.isLoadedStale;
  }

  // ***************************************************************************
  // ***************************************************************************

  // TODO: Rename (+ `Visible` in name)
  bool hasAccumulatedEvents() {
    if (_blockSyncSessionState == null &&
        blockCurrentItemModel._blockItemSyncSessionState == null) {
      return false;
    }
    return ui.hasVisibleViews(includeDescendants: true);
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Entry point called when this Block receives an event targeted at the dataset level
  /// (e.g., [BlockReactionTarget.block]).
  ///
  /// Manages session instantiation, appends the received event info, records viewport
  /// strategies, and recalculates the structural [dataState].
  void _receiveEvent({
    required ExecutionTrace executionTrace,
    required EventSourceType eventSourceType,
    required EventDataKind eventDataKind,
    required List<Type> eventDataTypes,
    required BlockViewportSyncStrategy? syncStrategyOnFullQueryMode,
    required BlockViewportSyncStrategy? syncStrategyOnPageableQueryMode,
    required List<ID>? effectedItemIds,
  }) {
    // 1. Inactive blocks in 'none' state do not accumulate background events
    if (dataState.isNone) {
      return;
    }

    if (eventDataTypes.isEmpty) {
      return;
    }

    // 2. Resolve dataset-level reaction types
    final Set<Type> blockReactionTypes =
        getResolvedReactionDataTypes(target: BlockReactionTarget.block);

    if (blockReactionTypes.isEmpty) {
      return;
    }

    final bool isEffected = DataTypeEventUtils.hasIntersection(
      blockReactionTypes,
      eventDataTypes.toSet(),
    );

    if (!isEffected) {
      return;
    }

    executionTrace.addNonControllableCall(
      codeId: "#087000",
      caller: this,
      methodName: "_updateBlockSyncSessionState",
      suffixShortDesc: "",
      parameters: {
        "eventSourceType": eventSourceType,
        "eventDataKind": eventDataKind,
        "eventDataTypes": eventDataTypes,
        "syncStrategyOnFullQueryMode": syncStrategyOnFullQueryMode,
        "syncStrategyOnPageableQueryMode": syncStrategyOnPageableQueryMode,
        "effectedItemIds": effectedItemIds,
      },
    );

    // 3. Accumulate event metadata and transition BlockDataState to stale
    _updateBlockSyncSessionState(
      executionTrace: executionTrace,
      eventSourceType: eventSourceType,
      mainDataTypes: eventDataKind == EventDataKind.main ? eventDataTypes : [],
      extraDataTypes:
          eventDataKind == EventDataKind.extra ? eventDataTypes : [],
      syncStrategyOnFullQueryMode: syncStrategyOnFullQueryMode,
      syncStrategyOnPageableQueryMode: syncStrategyOnPageableQueryMode,
      effectedItemIds: effectedItemIds ?? [],
      requiresMaxSyncStrategy: syncStrategyOnFullQueryMode != null ||
          syncStrategyOnPageableQueryMode != null,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  void __clearItemsWithDataState({
    required XBlock<ID, ITEM, ITEM_DETAIL, FORM_PATCH> thisXBlock,
    required BlockDataState blockDataState,
    required bool currentHasPendingInvalidation,
    required FormDataState formDataState,
    required bool errorInFilter,
    required bool resetSyncSessionState,
    required bool resetRefreshItemCondition,
  }) {
    __assertThisXBlock(thisXBlock);
    //
    _blockData._clearItemsWithDataState(
      blockDataState: blockDataState,
      errorInFilter: errorInFilter,
      resetSyncSessionState: resetSyncSessionState,
      resetRefreshItemCondition: resetRefreshItemCondition,
    );
    blockCurrentItemModel._setBlockItemDataState(
      newBlockItemDataState: BlockItemDataStateNone(),
    );
    //
    if (formModel != null) {
      formModel!._clearDataWithDataState(formDataState: formDataState);
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  void __clearWithDataStateAndChildrenToNonCascade({
    required XBlock<ID, ITEM, ITEM_DETAIL, FORM_PATCH> thisXBlock,
    required BlockDataState blkDataState,
    required bool currentHasPendingInvalidation,
    required FormDataState frmDataState,
    required bool errorInFilter,
    required bool resetSyncSessionState,
    required bool resetRefreshItemCondition,
  }) {
    __assertThisXBlock(thisXBlock);
    //
    __clearItemsWithDataState(
      thisXBlock: thisXBlock,
      blockDataState: blkDataState,
      currentHasPendingInvalidation: currentHasPendingInvalidation,
      formDataState: frmDataState,
      errorInFilter: errorInFilter,
      resetSyncSessionState: resetSyncSessionState,
      resetRefreshItemCondition: resetRefreshItemCondition,
    );
    //
    for (var childXBlock in thisXBlock.childXBlocks) {
      childXBlock.block.__clearWithDataStateAndChildrenToNonCascade(
        thisXBlock: childXBlock,
        blkDataState: BlockDataStateNone(),
        currentHasPendingInvalidation: false,
        frmDataState: FormDataStateNone(),
        errorInFilter: false,
        resetSyncSessionState: true,
        resetRefreshItemCondition: true,
      );
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  void _clearAllChildrenBlocksToNone({
    required XBlock<ID, ITEM, ITEM_DETAIL, FORM_PATCH> thisXBlock,
  }) {
    __assertThisXBlock(thisXBlock);
    //
    for (var childXBlock in thisXBlock.childXBlocks) {
      childXBlock.block.__clearWithDataStateAndChildrenToNonCascade(
        thisXBlock: childXBlock,
        blkDataState: BlockDataStateNone(),
        currentHasPendingInvalidation: false,
        frmDataState: FormDataStateNone(),
        errorInFilter: false,
        resetSyncSessionState: true,
        resetRefreshItemCondition: true,
      );
    }
  }

  void _clearAllChildrenBlocksToPending({
    required XBlock<ID, ITEM, ITEM_DETAIL, FORM_PATCH> thisXBlock,
  }) {
    __assertThisXBlock(thisXBlock);
    //
    for (var childXBlock in thisXBlock.childXBlocks) {
      childXBlock.block.__clearWithDataStateAndChildrenToNonCascade(
        thisXBlock: childXBlock,
        blkDataState: BlockDataStatePending(),
        currentHasPendingInvalidation: false,
        frmDataState: FormDataStateNone(),
        errorInFilter: false,
        resetSyncSessionState: true,
        resetRefreshItemCondition: true,
      );
    }
  }

  // ***************************************************************************
  // ************ TYPES ********************************************************
  // ***************************************************************************

  @override
  Type getItemIdType() {
    return ID;
  }

  @override
  Type getItemType() {
    return ITEM;
  }

  Type getItemDetailType() {
    return ITEM_DETAIL;
  }

  Type getFilterPatchType() {
    return FILTER_PATCH;
  }

  Type getFilterCriteriaType() {
    return FILTER_CRITERIA;
  }

  Type getCreationPresetType() {
    return CREATION_PRESET;
  }

  Type getFormPatchType() {
    return FORM_PATCH;
  }

  // ***************************************************************************
  // ***************************************************************************

  void _broadcastBlockHidden() {
    // FlutterArtist.codeFlowLogger._addEvent(
    //   ownerClassInstance: this,
    //   event: "Block '${getClassName(this)}' just hides all UI Components!",
    //   isLibCode: true,
    // );
    if (effectiveConfig.onHideAction == BlockHiddenAction.clear) {
      Future.delayed(
        const Duration(seconds: 0),
        () {
          clearItems();
        },
      );
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  @_ExecutionUnitMethodAnnotation()
  @_BlockClearItemsAnnotation()
  Future<void> _unitClearItems({
    required ExecutionTrace executionTrace,
    required ExecutionUnitType executionUnitType,
    required XBlock<ID, ITEM, ITEM_DETAIL, FORM_PATCH> thisXBlock,
    required BlockClearItemsIntent<ID, ITEM, ITEM_DETAIL> executionIntent,
  }) async {
    __assertThisXBlock(thisXBlock);
    thisXBlock._createAndSetBlockExecutionIntentDone(
      lastIntentInfo: "Clear Items",
    );
    //
    executionTrace.addInfo(
      codeId: "#007000",
      shortDesc:
          "Begin ${debugObjHtml(this)} > ${executionUnitType.asDebugExecutionUnit()}.",
    );
    executionTrace.addInfo(
      codeId: "#007020",
      shortDesc:
          "Clear all item of ${debugObjHtml(this)} and set to <b>pending</b>. "
          "Clear all data of child blocks and set them to <b>none</b>."
          "${_childBlocks.isEmpty ? '\n   ** No children -> Nothing to do!' : ''}",
    );
    //
    executionIntent.resultWrapper._setResult(
      BlockClearItemsResult<ID, ITEM, ITEM_DETAIL>(precheck: null),
      objectCaller: this,
      methodName: '_unitClearItems',
    );
    __clearWithDataStateAndChildrenToNonCascade(
      thisXBlock: thisXBlock,
      blkDataState: BlockDataStatePending(),
      currentHasPendingInvalidation: false,
      frmDataState: FormDataStateNone(),
      errorInFilter: false,
      resetSyncSessionState: true,
      resetRefreshItemCondition: true,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  @_ExecutionUnitMethodAnnotation()
  @_BlockQueryAnnotation()
  @_BlockQueryMorePageAnnotation()
  @_BlockQueryNextPageAnnotation()
  @_BlockQueryPreviousPageAnnotation()
  @_BlockQueryAndPrepareToEditAnnotation()
  @_BlockQueryAndPrepareToCreateAnnotation()
  Future<void> _unitQuery({
    required ExecutionTrace executionTrace,
    required ExecutionUnitType executionUnitType,
    required XBlock<ID, ITEM, ITEM_DETAIL, FORM_PATCH> thisXBlock,
    required BlockQueryIntent<ID, ITEM, ITEM_DETAIL> executionIntent,
  }) async {
    __assertThisXBlock(thisXBlock);

    final QueryHint initialQueryHint = thisXBlock.queryHint;
    final bool applyForceReloadCurrItem =
        thisXBlock.xBlockCurrentItemModel.forceReloadCurrItem;

    thisXBlock._setQueriedTrue();
    thisXBlock._createAndSetBlockExecutionIntentDone(lastIntentInfo: "Query");
    thisXBlock.resetExecutionHints();

    executionTrace.addInfo(
      codeId: "#003000",
      shortDesc:
          "${debugObjHtml(this)} -> Begin ${executionUnitType.asDebugExecutionUnit()}.",
    );

    final executionResult = executionIntent.resultWrapper._setResult(
      BlockQueryResult<ID, ITEM, ITEM_DETAIL>._(),
      objectCaller: this,
      methodName: '_unitQuery',
    );

    final XFilterModel xFilterModel = thisXBlock.xFilterModel;
    final FilterModel filterModel = xFilterModel.filterModel;
    final FilterCriteriaSnapshot<FILTER_CRITERIA>?
        committedFilterCriteriaSnapshot =
        filterModel._committedFilterCriteriaSnapshot
            as FilterCriteriaSnapshot<FILTER_CRITERIA>?;

    final bool provideItemsContext =
        ui.hasBlockContext(includeDescendants: true);

    executionTrace.addInfo(
      codeId: "#003020",
      shortDesc: "@provideItemsContext: ${debugObjHtml(provideItemsContext)}.",
      tipDocument: TipDocument.blockActiveUiComponents,
    );

    // =========================================================================
    // 1. UNIFIED STRATEGY RESOLUTION (SINGLE SOURCE OF TRUTH)
    // =========================================================================
    final DebugBlockSyncSessionState<ID>? currentSyncSessionState =
        _blockSyncSessionState;

    final BlockQueryPlan<ID> queryPlan =
        BlockQueryStrategyResolver.resolveQueryPlan<ID>(
      block: this,
      syncSessionState: currentSyncSessionState,
      queryHint: initialQueryHint,
      provideItemsContext: provideItemsContext,
    );

    final TraceStep step = executionTrace.addInfo(
      codeId: "#003044",
      shortDesc: "Calculated Query Plan (${debugObjHtml(this)}):",
      parameters: {
        "action": queryPlan.action,
        "viewportSyncStrategy": queryPlan.viewportSyncStrategy,
        "targetItemIds (count)": queryPlan.targetItemIds.length,
      },
      snapshot: _blockSyncSessionState == null
          ? null
          : BlockSyncDiagnosticSnapshot<ID>(
              syncSessionState: _blockSyncSessionState,
              blockDataState: dataState,
              effectiveConfig: effectiveConfig,
              itemIds: itemIds,
              parentBlockCurrentItemId: parentBlockCurrentItemId,
              filterCriteria: filterCriteria,
              queryHint: initialQueryHint,
              provideItemsContext: provideItemsContext,
            ),
    );

    // =========================================================================
    // 2. NO-OP SHORT CIRCUIT (PRESERVE VIEWPORT)
    // =========================================================================
    if (queryPlan.action == null) {
      executionTrace.addInfo(
        codeId: "#003060",
        shortDesc:
            "QueryPlan action is NULL -> Skip query execution and preserve active viewport.",
      );

      // Reconciled successfully with zero mutations: Clear event session
      if (_blockSyncSessionState != null) {
        _resetBlockSyncSessionState(executionTrace: executionTrace);
        if (dataState.isLoadedStale) {
          _blockData._setBlockDataState(
            newBlockDataState: const BlockDataStateLoadedFresh(),
          );
        }
      }

      // Delegate selection fallback without triggering network mutations
      _handleSelectionWhenQuerySkipped(
        executionTrace: executionTrace,
        thisXBlock: thisXBlock,
        applyForceReloadCurrItem: applyForceReloadCurrItem,
      );
      return;
    }

    // =========================================================================
    // 3. FILTER MODEL VALIDATION & CASCADE ERROR GUARD
    // =========================================================================
    if (committedFilterCriteriaSnapshot == null ||
        committedFilterCriteriaSnapshot.isError) {
      executionTrace.addInfo(
        codeId: "#003260",
        shortDesc:
            "Error in FilterModel of ${debugObjHtml(this)}, keep block data state",
      );
      //
      executionResult._setFilterError();
      //
      __stopQueryWithFilterErrorCascade(
        thisXBlock: thisXBlock,
        blockErrorInfo: null,
      );
      return;
    }

    committedFilterCriteriaSnapshot
        as FilterCriteriaSnapshotSuccess<FILTER_CRITERIA>;
    final bool filterCriteriaChanged =
        _blockData._isFilterCriteriaSnapshotChanged(
      newFilterCriteriaSnapshot: committedFilterCriteriaSnapshot,
    );

    final BlockResolvedQueryAction resolvedQueryAction = queryPlan.action!;
    final BlockViewportSyncStrategy viewportSyncStrategy =
        queryPlan.viewportSyncStrategy ?? BlockViewportSyncStrategy.nativeQuery;

    final BlockErrorMethod performQryMethod = switch (resolvedQueryAction) {
      BlockResolvedQueryAction.performQuery => BlockErrorMethod.performQuery,
      BlockResolvedQueryAction.performQueryByItemIds =>
        BlockErrorMethod.performQueryByItemIds,
    };

    executionTrace.addInfo(
      codeId: "#003050",
      shortDesc: "Resolved Execution Action:",
      parameters: {
        "resolvedQueryAction": resolvedQueryAction.name,
        "viewportSyncStrategy": viewportSyncStrategy.name,
        "performQryMethod": performQryMethod.name,
      },
    );

    BlockDataState newBlockDataState = dataState;
    List<ITEM>? queriedItemList;
    PaginationInfo? queriedPaginationInfo;
    final ITEM? candidateCurrItem;
    bool queried = false;

    ActionResultState queryResultState;
    BlockErrorInfo? blkErrorInfo;
    ListUpdateStrategy realListUpdateStrategy;

    final Pageable? willBeUsedPageable =
        thisXBlock.getWillBeUsedPageable(thisXBlock.queryType);
    List<ID>? itemIdsToQry;

    // =========================================================================
    // 4. REMOTE DATA FETCH EXECUTION
    // =========================================================================
    if (thisXBlock.queryType == QueryType.realQuery) {
      executionTrace.addInfo(
        codeId: "#003280",
        shortDesc: "@queryType: ${debugObjHtml(thisXBlock.queryType)}.",
        tipDocument: TipDocument.blockQueryType,
      );

      _blockData._nativeQueryMode = effectiveConfig.nativeQueryMode;
      final QueryType newQueryType = thisXBlock.queryType;
      final bool queryTypeChanged = _lastQueryType != newQueryType;
      _lastQueryType = newQueryType;

      try {
        _blockData._backupManualArrangementBeforeQueryIfNeed();
        __refreshQueryingState(isQuerying: true);

        final SortableCriteria sortableCriteria = serverSideSortModel != null
            ? serverSideSortModel!.sortableCriteria
            : SortableCriteria._empty();

        if (resolvedQueryAction == BlockResolvedQueryAction.performQuery) {
          debug._performQueryCount++;
          debug._lastPerformQueryItemIds = {};
          debug._lastViewportSyncStrategy = queryPlan.viewportSyncStrategy;

          executionTrace.addControllableCall(
            codeId: "#003340",
            caller: this,
            methodName: "performQuery",
            suffixShortDesc: "",
            parameters: {
              "queryType": _lastQueryType,
              "parentBlockCurrentItem": parent?.currentItem,
              "filterCriteria": committedFilterCriteriaSnapshot.criteriaOrNull,
              "sortableCriteria": sortableCriteria,
              "viewportSyncStrategy": debug._lastViewportSyncStrategy,
              "pageable": willBeUsedPageable,
            },
          );

          final ApiResult<PageData<ITEM>?> result = await performQuery(
            parentBlockCurrentItem: parent?.currentItem,
            filterCriteria: committedFilterCriteriaSnapshot.filterCriteria,
            sortableCriteria: sortableCriteria,
            pageable: willBeUsedPageable,
          );

          result.throwIfError();
          queriedItemList = result.data?.items;
          queriedPaginationInfo = result.data?.paginationInfo;
        }
        // resolvedQueryAction == performQueryByItemIds
        else {
          itemIdsToQry = queryPlan.targetItemIds.toList();
          debug._performQueryByItemIdsCount++;
          debug._lastPerformQueryItemIds = queryPlan.targetItemIds;
          debug._lastViewportSyncStrategy = queryPlan.viewportSyncStrategy;

          executionTrace.addControllableCall(
            codeId: "#003350",
            caller: this,
            methodName: "performQueryByItemIds",
            suffixShortDesc: "",
            parameters: {
              "queryType": _lastQueryType,
              "parentBlockCurrentItem": parent?.currentItem,
              "filterCriteria": committedFilterCriteriaSnapshot.criteriaOrNull,
              "sortableCriteria": sortableCriteria,
              "viewportSyncStrategy": debug._lastViewportSyncStrategy,
              "targetItemIds": itemIdsToQry,
            },
          );

          final ApiResult<ListData<ITEM>?> result = await performQueryByItemIds(
            parentBlockCurrentItem: parent?.currentItem,
            filterCriteria: committedFilterCriteriaSnapshot.filterCriteria,
            sortableCriteria: sortableCriteria,
            itemIds: itemIdsToQry,
          );

          result.throwIfError();
          queriedItemList = result.data?.items;
          queriedPaginationInfo = null;
        }

        _resetBlockSyncSessionState(executionTrace: executionTrace);
        queried = true;
        queryResultState = ActionResultState.success;

        executionTrace.addInfo(
          codeId: "#003360",
          shortDesc: "Got @queriedItemList: ${debugObjHtml(queriedItemList)}.",
          tipDocument: TipDocument.pageData,
        );
      } catch (e, stackTrace) {
        queryResultState = ActionResultState.fail;
        queriedItemList = null;
        queriedPaginationInfo = null;

        blkErrorInfo = BlockErrorInfo(
          blockErrorMethod: performQryMethod,
          error: e,
          errorStackTrace: stackTrace,
        );

        final errorInfo = _handleError(
          module: shelf,
          methodName: performQryMethod.name,
          error: e,
          stackTrace: stackTrace,
          showSnackBar: true,
          tipDocument: TipDocument.blockPerformQuery,
        );
        executionResult._setErrorInfo(errorInfo: errorInfo);

        executionTrace.addInfo(
          codeId: "#003400",
          shortDesc:
              "The ${debugObjHtml(this)}.${performQryMethod.name}() method was called with an error!",
          errorInfo: errorInfo,
        );
      } finally {
        __refreshQueryingState(isQuerying: false);
      }

      final bool isPageShifting;
      if (willBeUsedPageable == null) {
        isPageShifting = !filterCriteriaChanged;
      } else {
        final int currentPage = _blockData._paginationInfo?.currentPage ?? 0;
        final int targetPage = willBeUsedPageable.page;
        isPageShifting = !filterCriteriaChanged && currentPage != targetPage;
      }

      final calculationInput = BlockQueryCalculatorInput(
        queryResultState: queryResultState,
        blockErrorOrigin: BlockErrorOrigin.directFetch,
        blockErrorInfo: blkErrorInfo,
        currentDataState: dataState,
        syncStrategy: viewportSyncStrategy,
        filterCriteriaChanged: filterCriteriaChanged,
        isQueryMore: executionIntent.isQueryMoreFlow,
        isPageShifting: isPageShifting,
        hasRemoveItemIds: false,
        queryTypeChanged: queryTypeChanged,
        suggestedListUpdateStrategy: thisXBlock.listUpdateStrategy,
      );

      final BlockQueryCalculatorResult calculationResult =
          BlockQueryStateCalculator.calculate(calculationInput);

      realListUpdateStrategy = calculationResult.realListUpdateStrategy;
      newBlockDataState = calculationResult.newBlockDataState;

      if (blkErrorInfo != null) {
        executionTrace.addInfo(
          codeId: "#003460",
          shortDesc:
              "${debugObjHtml(this)} --> Query error -> newBlockDataState: $newBlockDataState",
        );
        _blockData._updateStateAfterQueryError(
          newBlockDataState: newBlockDataState,
        );
        final List<XBlock> descendantXBlocks = thisXBlock.getDescendantXBlocks(
          sameFilterOnly: true,
        );

        __stopDescendantQueryWithError(
          descendantXBlocks: descendantXBlocks,
          blockErrorOrigin: BlockErrorOrigin.directFetch,
        );
        return;
      }
    }
    // thisXBlock.queryType == QueryType.queryEmpty
    else {
      // Empty Query Mode
      debug._lastPerformQueryItemIds = null;
      debug._lastViewportSyncStrategy = null;
      _blockData._nativeQueryMode = effectiveConfig.nativeQueryMode;
      _lastQueryType = thisXBlock.queryType;
      realListUpdateStrategy = ListUpdateStrategy.replace;
      newBlockDataState = const BlockDataStateLoadedFresh();
      queriedItemList = [];
      queriedPaginationInfo = null;
      queryResultState = ActionResultState.success;

      executionTrace.addInfo(
        codeId: "#003500",
        shortDesc: "Debug:",
        parameters: {
          "queryType": _lastQueryType,
          "viewportSyncStrategy": debug._lastViewportSyncStrategy,
          "performQueryItemIds": debug._lastPerformQueryItemIds,
          "queriedItemList": queriedItemList,
          "queriedPaginationInfo": queriedPaginationInfo,
          "queryResultState": queryResultState,
        },
      );
    }

    executionTrace.addInfo(
      codeId: "#003520",
      shortDesc: "Calculated:",
      parameters: {
        "realListUpdateStrategy": realListUpdateStrategy,
      },
    );

    final List<ID> removeItemIds = [];
    if (queriedItemList != null &&
        realListUpdateStrategy == ListUpdateStrategy.merge) {
      if (itemIdsToQry != null && itemIdsToQry.isNotEmpty) {
        for (final ID itmId in itemIdsToQry) {
          final ITEM? found =
              queriedItemList.firstWhereOrNull((it) => it.id == itmId);
          if (found == null) {
            removeItemIds.add(itmId);
          }
        }
      }
    }

    // =========================================================================
    // 5. UPDATE STORAGE & DATASET
    // =========================================================================
    final ITEM? currItem = currentItem;
    try {
      executionTrace.addNonControllableCall(
        codeId: "#003540",
        caller: this,
        methodName: "__processQueryResult",
        suffixShortDesc: "",
        parameters: {
          "committedFilterCriteriaSnapshot": committedFilterCriteriaSnapshot,
          "usedPageable": willBeUsedPageable,
          "queriedItemList": queriedItemList,
          "queriedPaginationInfo": queriedPaginationInfo,
          "queryResultState": queryResultState,
        },
      );
      final processedQueryResult = __processQueryResult(
        usedFilterCriteriaSnapshot: committedFilterCriteriaSnapshot,
        usedPageable: willBeUsedPageable,
        queriedItemList: queriedItemList,
        queriedPaginationInfo: queriedPaginationInfo,
        newBlockDataState: newBlockDataState,
        queryResultState: queryResultState,
      );

      _blockData._updateData(
        executionTrace: executionTrace,
        forceListUpdateStrategy: realListUpdateStrategy,
        processedQueryResult: processedQueryResult,
        removeItemIds: removeItemIds,
      );
    } catch (e, stackTrace) {
      final ErrorInfo errorInfo = _handleError(
        module: shelf,
        methodName: '__blockData._updateData()',
        error: e,
        stackTrace: stackTrace,
        showSnackBar: true,
        tipDocument: null,
      );
      executionResult._setErrorInfo(errorInfo: errorInfo);
      executionTrace.addInfo(
        codeId: "#003560",
        shortDesc: "Update queried data to block --> error.",
        errorInfo: errorInfo,
      );
      return;
    }

    // =========================================================================
    // 6. CURRENT ITEM EVALUATION & DOWNSTREAM SYNCHRONIZATION
    // =========================================================================
    final bool currentItemInList = currItem != null && containsItem(currItem);
    candidateCurrItem = currentItemInList ? currItem : null;

    executionTrace.addInfo(
      codeId: "#003580",
      shortDesc: "@currentItemInList: ${debugObjHtml(currentItemInList)}.",
    );

    if (!currentItemInList) {
      executionTrace.addInfo(
        codeId: "#003600",
        shortDesc: "Set currentItem to <b>null</b>.",
      );
      blockCurrentItemModel._setCurrentDataAndItemDataState(
        id: null,
        item: null,
        itemDetail: null,
      );

      if (formModel != null) {
        executionTrace.addInfo(
          codeId: "#003610",
          shortDesc:
              "Clear ${debugObjHtml(formModel)} data and set to <b>none</b>.",
        );
        formModel!
            ._clearDataWithDataState(formDataState: const FormDataStateNone());
      }
      executionTrace.addInfo(
        codeId: "#003620",
        shortDesc:
            "Clear data of all child blocks and set them to <b>none</b> state."
            "${_childBlocks.isEmpty ? '\n   ** No children -> Nothing to do!' : ''}",
      );
      _clearAllChildrenBlocksToNone(thisXBlock: thisXBlock);
    } else {
      switch (newBlockDataState) {
        case BlockDataStateNone():
        case BlockDataStatePending():
        case BlockDataStateLoadedStale():
          _clearAllChildrenBlocksToNone(thisXBlock: thisXBlock);
        case BlockDataStateLoadedFresh():
          break;
      }
    }

    if (thisXBlock.xShelf.naturalMode && formMode == BlockFormMode.creation) {
      executionTrace.addInfo(
        codeId: "#003660",
        shortDesc:
            "This query in naturalMode and formMode is creation --> do nothing.",
      );
      return;
    }

    final BlockAfterQueryDirective afterQueryDirective =
        thisXBlock.afterQueryDirective;
    if (!thisXBlock.xShelf.naturalMode && !queried) {
      return;
    }

    executionTrace.addInfo(
      codeId: "#003700",
      shortDesc: "@afterQueryDirective: ${debugObjHtml(afterQueryDirective)}.",
    );

    if (afterQueryDirective == BlockAfterQueryDirective.clearCurrentItem) {
      executionTrace.addExecutionIntent(
        codeId: "#003720",
        owner: this,
        executionIntentType: BlockCurrentItemModelClearCurrentItemIntent,
        suffixShortDesc: "@afterQueryDirective",
      );
      thisXBlock.xBlockCurrentItemModel
          ._createAndSetBlockCurrentItemModelExecutionIntentClearCurrentItem();
      return;
    } else if (afterQueryDirective == BlockAfterQueryDirective.createNewItem) {
      executionTrace.addExecutionIntent(
        codeId: "#003740",
        owner: this,
        executionIntentType: BlockCurrentItemModelPrepareFormToCreateItemIntent,
        suffixShortDesc: "@afterQueryDirective",
      );
      thisXBlock.xBlockCurrentItemModel
          ._createAndSetBlockCurrentItemModelExecutionIntentPrepareFormToCreateItem(
        xBlock: thisXBlock,
        initDirty: false,
        formPatch: null,
      );
      return;
    }

    if (itemCount == 0) {
      return;
    }

    final BlockSetCurrentItemDirective setCurrentItemDirective =
        switch (afterQueryDirective) {
      BlockAfterQueryDirective.clearCurrentItem ||
      BlockAfterQueryDirective.createNewItem =>
        throw UnimplementedError("Handled in early returns above."),
      BlockAfterQueryDirective.setAnItemAsCurrentIfNeed =>
        BlockSetCurrentItemDirective.setAnItemAsCurrentIfNeed,
      BlockAfterQueryDirective.setAnItemAsCurrent =>
        BlockSetCurrentItemDirective.setAnItemAsCurrent,
      BlockAfterQueryDirective.setAnItemAsCurrentThenLoadForm =>
        BlockSetCurrentItemDirective.setAnItemAsCurrentThenLoadForm,
    };

    executionTrace.addInfo(
      codeId: "#003780",
      shortDesc:
          "Calculated >> @setCurrentItemDirective: ${debugObjHtml(setCurrentItemDirective)}.",
    );
    executionTrace.addExecutionIntent(
      codeId: "#003800",
      owner: this,
      executionIntentType: BlockCurrentItemModelSetCurrentItemIntent,
      suffixShortDesc: "@afterQueryDirective",
    );

    thisXBlock.xBlockCurrentItemModel
        ._createAndSetBlockCurrentItemModelExecutionIntentSetCurrentItem(
      setCurrentItemDirective: setCurrentItemDirective,
      newQueriedList: queriedItemList ?? [],
      inputCandidateCurrItem: candidateCurrItem,
      forceReloadItem: false,
      formLoadHint: null,
    );
  }

  /// Handles selection fallback when remote query is short-circuited (Action is NULL).
  void _handleSelectionWhenQuerySkipped({
    required ExecutionTrace executionTrace,
    required XBlock<ID, ITEM, ITEM_DETAIL, FORM_PATCH> thisXBlock,
    required bool applyForceReloadCurrItem,
  }) {
    BlockSetCurrentItemDirective? setCurrentItemDirective;
    final defaultAfterQueryDirective = FlutterArtist.defaultAfterQueryDirective;
    final defaultDirective =
        defaultAfterQueryDirective.toSetCurrentItemDirective();

    if (thisXBlock.xShelf.naturalMode) {
      executionTrace.addInfo(
        codeId: "#003080",
        shortDesc: "Currently, ${debugObjHtml(this)} query in naturalMode.",
      );
      if (formModel?.formMode == BlockFormMode.creation) {
        executionTrace.addInfo(
          codeId: "#003100",
          shortDesc:
              "The ${debugObjHtml(this)} is in creation mode --> cancel query.",
        );
        return;
      }
      setCurrentItemDirective = defaultDirective;
    } else {
      if (thisXBlock.setCurrentItemDirective != null) {
        setCurrentItemDirective = thisXBlock.setCurrentItemDirective!;
      }
    }

    if (currentItem == null && setCurrentItemDirective == null) {
      executionTrace.addInfo(
        codeId: "#003120",
        shortDesc:
            "The block has no currentItem and @setCurrentItemDirective is null --> Cancel query.",
      );
      return;
    }

    executionTrace.addExecutionIntent(
      codeId: "#003140",
      owner: this,
      executionIntentType: BlockCurrentItemModelSetCurrentItemIntent,
      suffixShortDesc: "",
    );

    thisXBlock.xBlockCurrentItemModel
        ._createAndSetBlockCurrentItemModelExecutionIntentSetCurrentItem(
      setCurrentItemDirective: setCurrentItemDirective ??
          BlockSetCurrentItemDirective.setAnItemAsCurrentIfNeed,
      newQueriedList: const [],
      inputCandidateCurrItem: null,
      forceReloadItem: applyForceReloadCurrItem,
      formLoadHint: null,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  @_ExecutionUnitMethodAnnotation()
  @_BlockDeleteSelectedItemsAnnotation()
  @_BlockDeleteCheckedItemsAnnotation()
  @_BlockDeleteCurrentItemAnnotation()
  @_BlockDeleteItemAnnotation()
  Future<void> _unitDeleteItem({
    required ExecutionTrace executionTrace,
    required ExecutionUnitType executionUnitType,
    required XBlock<ID, ITEM, ITEM_DETAIL, FORM_PATCH> thisXBlock,
    required BlockDeleteItemIntent<ID, ITEM, ITEM_DETAIL> executionIntent,
  }) async {
    __assertThisXBlock(thisXBlock);
    thisXBlock._createAndSetBlockExecutionIntentDone(
      lastIntentInfo: "Delete Item",
    );

    executionTrace.addInfo(
      codeId: "#008000",
      shortDesc:
          "${debugObjHtml(this)} --> Begin ${executionUnitType.asDebugExecutionUnit()} for ${debugObjHtml(this)}.",
    );

    const bool errorIfItemNotInTheBlock = true;

    executionTrace.addNonControllableCall(
      codeId: "#008020",
      caller: this,
      methodName: "checkBeforeDeleteItem",
      suffixShortDesc: "",
      parameters: {
        "item": executionIntent.item,
        "errorIfItemNotInTheBlock": errorIfItemNotInTheBlock,
      },
      note: "Call this method to check before deleting an item. "
          "(**) You can override ${debugObjHtml(this)}.isItemDeletionAllowed() method.",
    );

    final deletionResult = executionIntent.resultWrapper._setResult(
      BlockItemDeletionResult<ID, ITEM, ITEM_DETAIL>(
        candidateItem: executionIntent.item,
        precheck: null,
        errorInfo: null,
      ),
      objectCaller: this,
      methodName: '_unitDeleteItem',
    );

    final bool isCurrent = isCurrentItem(executionIntent.item);

    executionTrace.addInfo(
      codeId: "#008060",
      shortDesc: isCurrent
          ? "You are deleting the current item - ${debugObjHtml(executionIntent.item)}."
          : "You are deleting an item that is not the current item - ${debugObjHtml(executionIntent.item)}.",
    );

    final String methodName = "performDeleteItemById";
    ApiResult<void> result;
    final List<ID> effectedItemIds = [];

    try {
      final ID itemId = __getItemIdShowErr(executionIntent.item, showErr: true);
      __refreshDeletingState(isDeleting: true);

      executionTrace.addControllableCall(
        codeId: "#008160",
        caller: this,
        methodName: methodName,
        suffixShortDesc: "",
        parameters: {
          "itemId": itemId,
        },
      );

      result = await performDeleteItemById(itemId: itemId);
      result.throwIfError();

      executionTrace.addBroadcastEvent(
        codeId: "#008180",
        shortDesc:
            "${debugObjHtml(this)} > Fire event after deleting ${_debugItemTypeHtml()}($itemId).",
      );
      effectedItemIds.add(itemId);

      // Audit journal tracking via BlockOperationStep
      deletionResult.recordEviction(
        item: executionIntent.item,
        reason: ItemEvictionReason.explicitDeletion,
      );

      // External event propagation to observing shelves
      __broadcastEventFromBlockToOtherShelves(
        executionTrace: executionTrace,
        eventType: EventType.deletion,
        effectedItemIds: effectedItemIds,
      );
    } catch (e, stackTrace) {
      final ErrorInfo errorInfo = _handleError(
        module: shelf,
        methodName: methodName,
        error: e,
        stackTrace: stackTrace,
        showSnackBar: true,
        tipDocument: TipDocument.blockPerformDeleteItemById,
      );

      // Audit journal tracking for failures via BlockOperationStep
      deletionResult.recordItemOperationFailure(
        item: executionIntent.item,
        operation: methodName,
        errorInfo: errorInfo,
      );
      deletionResult._setErrorInfo(errorInfo: errorInfo);

      executionTrace.addInfo(
        codeId: "#008200",
        shortDesc:
            "The ${debugObjHtml(this)}.$methodName() method was called with an error!",
        errorInfo: errorInfo,
      );
      return;
    } finally {
      __refreshDeletingState(isDeleting: false);
    }

    showDeletedSnackBar();

    ITEM? siblingItem;

    // Branch A: Item is not the active currentItem
    if (!isCurrent) {
      executionTrace.addInfo(
        codeId: "#008240",
        shortDesc:
            "Remove ${debugObjHtml(executionIntent.item)} from ${debugObjHtml(this)}. (*) This item was not current item.",
      );
      await _removeItemFromList(
        executionTrace: executionTrace,
        removeItem: executionIntent.item,
      );
    }
    // Branch B: Item is the active currentItem -> Evict and select sibling fallback
    else {
      final String? itemContextComponent = ui.findVisibleItemContextView(
        includeDescendants: true,
      );
      executionTrace.addInfo(
        codeId: "#008250",
        shortDesc: "Debug:",
        parameters: {
          "itemContextComponent": itemContextComponent,
        },
        tipDocument: TipDocument.blockActiveUiComponents,
      );

      if (itemContextComponent != null) {
        executionTrace.addInfo(
          codeId: "#008260",
          shortDesc: "Finding sibling item...",
        );
        siblingItem = findSiblingItem(item: executionIntent.item);
      } else {
        siblingItem = null;
      }

      executionTrace.addInfo(
        codeId: "#008270",
        shortDesc: "Found sibling item:",
        parameters: {
          "siblingItem": siblingItem,
        },
      );

      executionTrace.addInfo(
        codeId: "#008280",
        shortDesc:
            "Remove ${debugObjHtml(executionIntent.item)} from ${debugObjHtml(this)}. (*) This item was current item.",
      );

      await _removeItemFromList(
        executionTrace: executionTrace,
        removeItem: executionIntent.item,
      );

      executionTrace.addInfo(
        codeId: "#008300",
        shortDesc: "${debugObjHtml(this)} --> set current item to <b>null</b>.",
      );
      blockCurrentItemModel._setCurrentDataAndItemDataState(
        id: null,
        item: null,
        itemDetail: null,
      );

      if (formModel != null) {
        executionTrace.addInfo(
          codeId: "#008320",
          shortDesc:
              "${debugObjHtml(formModel)} --> clear formModel, set dataState to <b>none</b>.",
        );
        formModel!._clearDataWithDataState(
          formDataState: const FormDataStateNone(),
        );
      }

      executionTrace.addInfo(
        codeId: "#008340",
        shortDesc: "Clear data of all child blocks and set them to <b>none</b>."
            "${_childBlocks.isEmpty ? '\n   ** No children -> Nothing to do!' : ''}",
      );

      for (final child in thisXBlock.childXBlocks) {
        deletionResult.recordCascadedEviction(
          childBlockName: child.name,
          targetState: const BlockDataStateNone(),
        );
      }

      _clearAllChildrenBlocksToNone(
        thisXBlock: thisXBlock,
      );

      // Select fallback sibling if present, otherwise record reset to null
      if (siblingItem != null) {
        deletionResult.recordCurrentTransition(
          previousItem: executionIntent.item,
          candidateItem: executionIntent.item,
          finalItem: siblingItem,
          trigger: CurrentItemTransitionTrigger.siblingFallback,
        );

        final setCurrentItemDirective =
            BlockSetCurrentItemDirective.setAnItemAsCurrentIfNeed;

        thisXBlock.xBlockCurrentItemModel
            ._createAndSetBlockCurrentItemModelExecutionIntentSetCurrentItem(
          setCurrentItemDirective: setCurrentItemDirective,
          newQueriedList: const [],
          inputCandidateCurrItem: siblingItem,
          forceReloadItem: false,
          formLoadHint: null,
        );
        thisXBlock.stagePredecessorResult(deletionResult);
      } else {
        deletionResult.recordCurrentTransition(
          previousItem: executionIntent.item,
          candidateItem: executionIntent.item,
          finalItem: null,
          trigger: CurrentItemTransitionTrigger.resetToNull,
        );
      }
    }

    executionTrace.addSeparator();
    executionTrace.addNonControllableCall(
      codeId: "#008400",
      caller: _EventDispatcher,
      methodName: "broadcastInternal",
      suffixShortDesc: "broadcast internal event",
      parameters: {
        "candidateCurrItem": siblingItem,
      },
    );
    //
    executionTrace.addNonControllableCall(
      codeId: "#008900",
      caller: _EventDispatcher,
      methodName: "broadcastInternal",
      suffixShortDesc: "broadcast internal event",
    );
    //
    // IN: _unitDeleteItem()
    // Broadcast Internal Events.
    //
    _EventDispatcher.broadcastInternal<ID>(
      eventType: EventType.deletion,
      eventBlock: this,
      effectedItemIds: effectedItemIds,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  @_ExecutionUnitMethodAnnotation()
  @_BlockDeleteItemsAnnotation()
  Future<void> _unitDeleteItems({
    required ExecutionTrace executionTrace,
    required ExecutionUnitType executionUnitType,
    required XBlock<ID, ITEM, ITEM_DETAIL, FORM_PATCH> thisXBlock,
    required BlockDeleteItemsIntent<ID, ITEM, ITEM_DETAIL> executionIntent,
  }) async {
    __assertThisXBlock(thisXBlock);
    thisXBlock._createAndSetBlockExecutionIntentDone(
      lastIntentInfo: "Delete Items",
    );

    executionTrace.addInfo(
      codeId: "#042000",
      shortDesc:
          "Begin ${debugObjHtml(this)} -> ${executionUnitType.asDebugExecutionUnit()}.",
      parameters: {
        "items": executionIntent.items,
        "stopIfError": executionIntent.stopIfError,
      },
    );

    final deletionResult = executionIntent.resultWrapper._setResult(
      BlockItemsDeletionResult<ID, ITEM, ITEM_DETAIL>(
        candidateItems: executionIntent.items,
      ),
      objectCaller: this,
      methodName: '_unitDeleteItems',
    );

    final ID? currItemId = currentItemId;
    ITEM? siblingItem;
    bool currentItemDeleted = false;

    final String methodName = "performDeleteItemById";

    final String? itemContextComponent = ui.findVisibleItemContextView(
      includeDescendants: true,
    );
    executionTrace.addInfo(
      codeId: "#042560",
      shortDesc: "Debug:",
      parameters: {
        "itemContextComponent": itemContextComponent,
      },
      tipDocument: TipDocument.blockActiveUiComponents,
    );

    for (ITEM delItem in [...executionIntent.items]) {
      ApiResult<void> result;
      try {
        final ID deletingItemId = __getItemIdShowErr(delItem, showErr: true);

        // Pre-capture sibling before the item leaves the memory list
        if (itemContextComponent != null && deletingItemId == currItemId) {
          siblingItem = findSiblingItem(item: delItem);
        }

        __refreshDeletingState(isDeleting: true);

        executionTrace.addControllableCall(
          codeId: "#042600",
          caller: this,
          methodName: methodName,
          suffixShortDesc: currItemId == deletingItemId
              ? ""
              : "* (Deleting an item that is not currentItem).",
          parameters: {
            "itemId": deletingItemId,
          },
        );

        result = await performDeleteItemById(itemId: deletingItemId);
        result.throwIfError();

        executionTrace.addInfo(
          codeId: "#042660",
          shortDesc:
              "The ${debugObjHtml(delItem)} item has been successfully deleted!",
        );

        // 1. Audit journal tracking via BlockOperationStep
        deletionResult.recordEviction(
          item: delItem,
          reason: ItemEvictionReason.explicitDeletion,
        );

        executionTrace.addInfo(
          codeId: "#042720",
          shortDesc: "Remove ${debugObjHtml(delItem)} from the list.",
        );

        // Remove item from in-memory collection
        await _removeItemFromList(
          executionTrace: executionTrace,
          removeItem: delItem,
        );

        // Current item evicted
        if (deletingItemId == currItemId) {
          executionTrace.addInfo(
            codeId: "#042760",
            shortDesc:
                "The current item has been deleted! Set current item to <b>null</b>.",
          );
          currentItemDeleted = true;

          blockCurrentItemModel._setCurrentDataAndItemDataState(
            id: null,
            item: null,
            itemDetail: null,
          );

          if (formModel != null) {
            executionTrace.addInfo(
              codeId: "#042780",
              shortDesc:
                  "Clear ${debugObjHtml(formModel)} and set to <b>none</b>.",
            );
            formModel!._clearDataWithDataState(
              formDataState: const FormDataStateNone(),
            );
          }

          executionTrace.addInfo(
            codeId: "#042800",
            shortDesc:
                "Clear all data of child blocks and set them to <b>none</b>."
                "${_childBlocks.isEmpty ? '\n   ** No children -> Nothing to do!' : ''}",
          );

          for (final child in thisXBlock.childXBlocks) {
            deletionResult.recordCascadedEviction(
              childBlockName: child.name,
              targetState: const BlockDataStateNone(),
            );
          }

          _clearAllChildrenBlocksToNone(
            thisXBlock: thisXBlock,
          );
        }
      } catch (e, stackTrace) {
        final ErrorInfo errorInfo = _handleError(
          module: shelf,
          methodName: methodName,
          error: e,
          stackTrace: stackTrace,
          showSnackBar: false,
          tipDocument: TipDocument.blockPerformDeleteItemById,
        );

        // 2. Audit journal tracking for failures via BlockOperationStep
        deletionResult.recordItemOperationFailure(
          item: delItem,
          operation: methodName,
          errorInfo: errorInfo,
        );

        executionTrace.addInfo(
          codeId: "#042840",
          shortDesc: "Error deleting item ${debugObjHtml(delItem)}",
          errorInfo: errorInfo,
        );

        if (executionIntent.stopIfError) {
          executionTrace.addInfo(
            codeId: "#042860",
            shortDesc:
                "@stopIfError: ${debugObjHtml(executionIntent.stopIfError)} --> Stop batch deletion!",
            errorInfo: errorInfo,
          );
          break;
        }
      } finally {
        __refreshDeletingState(isDeleting: false);
      }
    }

    final List<ID> effectedItemIds = [];

    // Broadcast external events across shelves if any deletions succeeded
    if (deletionResult.deletedItems.isNotEmpty) {
      effectedItemIds.addAll(deletionResult.deletedItems.map((i) => i.id));

      executionTrace.addBroadcastEvent(
        codeId: "#042900",
        shortDesc:
            "${debugObjHtml(this)} > Fire event after deleting (${deletionResult.deletedItems.length} items deleted!).",
      );

      __broadcastEventFromBlockToOtherShelves(
        executionTrace: executionTrace,
        eventType: EventType.deletion,
        effectedItemIds: effectedItemIds,
      );
    }

    // Feedback notifications derived from journal records
    if (deletionResult.failedOperations.isEmpty) {
      showDeletedSnackBar(
        customMessage: "${deletionResult.deletedItems.length} Item Deleted!",
      );
    } else {
      showMessageSnackBar(
        message: 'Deletion Results',
        details: [
          "${executionIntent.items.length} Target Items",
          "${deletionResult.deletedItems.length} Deleted",
          "${deletionResult.failedOperations.length} Failed",
        ],
      );
    }

    // =========================================================================
    // RESOLVE & SELECT NEXT CURRENT ITEM IF ACTIVE ITEM WAS DELETED
    // =========================================================================
    if (currentItemDeleted && isNotEmpty) {
      ITEM? nextCandidateItem;

      // 1. Verify if the previously captured sibling survived subsequent deletions
      if (siblingItem != null && containsItem(siblingItem)) {
        nextCandidateItem = siblingItem;
      }

      // 2. Fallback to designated index or first surviving item
      if (nextCandidateItem == null) {
        final int? suggestIdx = specifyItemIndexToSetAsCurrent();
        if (suggestIdx != null) {
          nextCandidateItem = findItemByIndex(suggestIdx);
        }
        nextCandidateItem ??= firstItem;
      }

      if (nextCandidateItem != null) {
        final setCurrentItemDirective =
            BlockSetCurrentItemDirective.setAnItemAsCurrentIfNeed;

        executionTrace.addExecutionIntent(
          codeId: "#042910",
          owner: this,
          executionIntentType: BlockCurrentItemModelSetCurrentItemIntent,
          suffixShortDesc:
              "Active item was deleted in batch. Designating fallback candidate: ${debugObjHtml(nextCandidateItem)}.",
        );

        thisXBlock.xBlockCurrentItemModel
            ._createAndSetBlockCurrentItemModelExecutionIntentSetCurrentItem(
          setCurrentItemDirective: setCurrentItemDirective,
          newQueriedList: const [],
          inputCandidateCurrItem: nextCandidateItem,
          forceReloadItem: false,
          formLoadHint: null,
        );
        thisXBlock.stagePredecessorResult(deletionResult);
      }
    }

    executionTrace.addSeparator();

    executionTrace.addInfo(
      codeId: "#042920",
      shortDesc: "After Deleting --> Process Internal Reaction.",
    );
    executionTrace.addNonControllableCall(
      codeId: "#042940",
      caller: _EventDispatcher,
      methodName: "broadcastInternal",
      suffixShortDesc: "broadcast internal event",
      parameters: {
        "candidateCurrItem": siblingItem,
      },
    );
    //
    executionTrace.addNonControllableCall(
      codeId: "#042980",
      caller: _EventDispatcher,
      methodName: "broadcastInternal",
      suffixShortDesc: "broadcast internal event",
    );
    //
    // IN: _unitDeleteItems()
    // Broadcast Internal Events.
    //
    _EventDispatcher.broadcastInternal<ID>(
      eventType: EventType.deletion,
      eventBlock: this,
      effectedItemIds: effectedItemIds,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  @_ExecutionUnitMethodAnnotation()
  @_BlockQuickItemCreationActionAnnotation()
  Future<void> _unitQuickCreateItem({
    required ExecutionTrace executionTrace,
    required ExecutionUnitType executionUnitType,
    required XBlock<ID, ITEM, ITEM_DETAIL, FORM_PATCH> thisXBlock,
    required BlockQuickItemCreationIntent<ID, ITEM, ITEM_DETAIL>
        executionIntent,
  }) async {
    __assertThisXBlock(thisXBlock);
    thisXBlock._createAndSetBlockExecutionIntentDone(
        lastIntentInfo: "Quick Item Creation Action");
    //
    executionTrace.addInfo(
      codeId: "#009000",
      shortDesc:
          "${debugObjHtml(this)} -> Begin ${executionUnitType.asDebugExecutionUnit()}",
    );
    final action = executionIntent.action;
    final BlockQuickItemCreationResult executionUnitResult =
        executionIntent.resultWrapper._setResult(
      BlockQuickItemCreationResult<ID, ITEM, ITEM_DETAIL>(),
      objectCaller: this,
      methodName: '_unitQuickCreateItem',
    );
    //
    // (No Precheck Again)
    //
    FILTER_CRITERIA blockCurrentFilterCriteria = filterCriteria!;
    //
    ApiResult<ITEM_DETAIL> result;
    final String methodName = "performQuickCreateItem";
    try {
      executionTrace.addControllableCall(
        codeId: "#009100",
        caller: action,
        methodName: methodName,
        suffixShortDesc: "",
      );
      //
      result = await action.performQuickCreateItem(
        parentBlockItem: parent?.currentItem,
      );
    } catch (e, stackTrace) {
      // Test Cases: [90b].
      final ErrorInfo errorInfo = _handleError(
        module: shelf,
        methodName: '${getClassName(action)}.$methodName',
        error: e,
        stackTrace: stackTrace,
        showSnackBar: true,
        tipDocument:
            TipDocument.blockQuickItemCreationActionPerformQuickCreateItem,
      );
      //
      executionUnitResult._setErrorInfo(
        errorInfo: errorInfo,
      );
      //
      executionTrace.addInfo(
        codeId: "#009200",
        shortDesc:
            "The ${debugObjHtml(action)}.$methodName() method was called with an error!",
        errorInfo: errorInfo,
      );
      return;
    }
    //
    try {
      executionTrace.addNonControllableCall(
        codeId: "#009220",
        caller: this,
        methodName: "_processSaveActionRestResult",
        suffixShortDesc: "",
      );
      // In: _unitQuickCreateItem
      final ErrorInfo? restErrorInfo = await _processSaveActionRestResult(
        executionTrace: executionTrace,
        thisXBlock: thisXBlock,
        isNew: true,
        callingClassName: getClassNameWithoutGenerics(action),
        calledMethodName: methodName,
        item: null,
        result: result,
      );
      if (restErrorInfo != null) {
        executionUnitResult._setErrorInfo(errorInfo: restErrorInfo);
      }
      return;
    } catch (e, stackTrace) {
      final ErrorInfo errorInfo = _handleError(
        module: shelf,
        methodName: "${getClassName(action)}.$methodName",
        error: e,
        stackTrace: stackTrace,
        showSnackBar: true,
        tipDocument:
            TipDocument.blockQuickItemCreationActionPerformQuickCreateItem,
      );
      //
      executionUnitResult._setErrorInfo(
        errorInfo: errorInfo,
      );
      //
      executionTrace.addInfo(
        codeId: "#009260",
        shortDesc:
            "The ${debugObjHtml(this)}._processSaveActionRestResult() method was called with an error!",
        errorInfo: errorInfo,
      );
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  @_ExecutionUnitMethodAnnotation()
  @_BlockQuickItemUpdateActionAnnotation()
  Future<void> _unitQuickUpdateItem({
    required ExecutionTrace executionTrace,
    required ExecutionUnitType executionUnitType,
    required XBlock<ID, ITEM, ITEM_DETAIL, FORM_PATCH> thisXBlock,
    required BlockQuickItemUpdateIntent<ID, ITEM, ITEM_DETAIL> executionIntent,
  }) async {
    __assertThisXBlock(thisXBlock);
    thisXBlock._createAndSetBlockExecutionIntentDone(
      lastIntentInfo: "Quick Item Update Action",
    );
    //
    executionTrace.addInfo(
      codeId: "#014000",
      shortDesc:
          "${debugObjHtml(this)} -> Begin ${executionUnitType.asDebugExecutionUnit()}",
    );
    final action = executionIntent.action;
    final BlockQuickItemUpdateResult executionUnitResult =
        executionIntent.resultWrapper._setResult(
      BlockQuickItemUpdateResult<ID, ITEM, ITEM_DETAIL>(),
      objectCaller: this,
      methodName: '_unitQuickUpdateItem',
    );
    //
    // No Need Precheck Again.
    //
    FILTER_CRITERIA blockCurrentFilterCriteria = filterCriteria!;
    //
    ApiResult<ITEM_DETAIL> result;
    final String methodName = "performQuickUpdateItem";
    try {
      executionTrace.addControllableCall(
        codeId: "#014020",
        caller: action,
        methodName: "performQuickUpdateItem",
        suffixShortDesc: "",
        parameters: {
          "parentBlockItem": parent?.currentItem,
          "filterCriteria": blockCurrentFilterCriteria,
        },
      );
      //
      result = await action.performQuickUpdateItem(
        parentBlockItem: parent?.currentItem,
      );
    } catch (e, stackTrace) {
      // Test Cases: [90b].
      final ErrorInfo errorInfo = _handleError(
        module: shelf,
        methodName: '${getClassName(action)}.$methodName',
        error: e,
        stackTrace: stackTrace,
        showSnackBar: true,
        tipDocument:
            TipDocument.blockQuickItemUpdateActionPerformQuickUpdateItem,
      );
      //
      executionUnitResult._setErrorInfo(
        errorInfo: errorInfo,
      );
      //
      executionTrace.addInfo(
        codeId: "#014060",
        shortDesc:
            "The ${debugObjHtml(action)}.performQuickUpdateItem() method was called with an error.",
        errorInfo: errorInfo,
      );
      return;
    }
    //
    try {
      executionTrace.addNonControllableCall(
        codeId: "#014100",
        caller: this,
        methodName: "_processSaveActionRestResult",
        suffixShortDesc: "",
      );
      // In: _unitQuickUpdateItem
      final ErrorInfo? restErrorInfo = await _processSaveActionRestResult(
        executionTrace: executionTrace,
        thisXBlock: thisXBlock,
        isNew: false,
        callingClassName: getClassNameWithoutGenerics(action),
        calledMethodName: methodName,
        result: result,
        item: action.item,
      );
      if (restErrorInfo != null) {
        executionUnitResult._setErrorInfo(errorInfo: restErrorInfo);
      }
      return;
    } catch (e, stackTrace) {
      final errorInfo = _handleError(
        module: shelf,
        methodName: "${getClassName(action)}.$methodName",
        error: e,
        stackTrace: stackTrace,
        showSnackBar: true,
        tipDocument:
            TipDocument.blockQuickItemUpdateActionPerformQuickUpdateItem,
      );
      //
      executionUnitResult._setErrorInfo(
        errorInfo: errorInfo,
      );
      //
      executionTrace.addInfo(
        codeId: "#014100",
        shortDesc:
            "The ${debugObjHtml(this)}._processSaveActionRestResult() method was called with an error.",
        errorInfo: errorInfo,
      );
      return;
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  @_ExecutionUnitMethodAnnotation()
  @_BlockBackendActionAnnotation()
  Future<void> _unitBackendAction({
    required ExecutionTrace executionTrace,
    required ExecutionUnitType executionUnitType,
    required XBlock<ID, ITEM, ITEM_DETAIL, FORM_PATCH> thisXBlock,
    required BlockBackendActionIntent<ID, ITEM, ITEM_DETAIL> executionIntent,
  }) async {
    __assertThisXBlock(thisXBlock);
    thisXBlock._createAndSetBlockExecutionIntentDone(
        lastIntentInfo: "Block Backend Action");
    //
    executionTrace.addInfo(
      codeId: "#045000",
      shortDesc:
          "Begin ${debugObjHtml(this)} ->  ${executionUnitType.asDebugExecutionUnit()}.",
    );
    final action = executionIntent.action;
    final executionUnitResult = executionIntent.resultWrapper._setResult(
      BlockBackendActionResult<ID, ITEM, ITEM_DETAIL>(),
      objectCaller: this,
      methodName: '_unitBackendAction',
    );
    //
    final FILTER_CRITERIA blockCurrentFilterCriteria = filterCriteria!;
    //
    ApiResult<ListData<ID>?> actionResult;
    try {
      executionTrace.addControllableCall(
        codeId: "#045100",
        caller: action,
        methodName: "performBackendOperation",
        suffixShortDesc: "",
        parameters: {
          "parentBlockItem": parent?.currentItem,
          "filterCriteria": blockCurrentFilterCriteria,
        },
      );
      //
      actionResult = await action.performBackendOperation(
        parentBlockItem: parent?.currentItem,
      );
    } catch (e, stackTrace) {
      final ErrorInfo errorInfo = _handleError(
        module: shelf,
        methodName: '${getClassName(action)}.performBackendOperation',
        error: e,
        stackTrace: stackTrace,
        showSnackBar: true,
        tipDocument: TipDocument.blockBackendActionPerformAction,
      );
      //
      executionUnitResult._setErrorInfo(
        errorInfo: errorInfo,
      );
      executionTrace.addInfo(
        codeId: "#045200",
        shortDesc:
            "The ${debugObjHtml(action)}.performBackendOperation() method was called with an error!",
        errorInfo: errorInfo,
      );
      return;
    }
    // Error.
    if (actionResult.error != null) {
      final ErrorInfo errorInfo = _handleRestError(
        shelf: shelf,
        methodName: "${getClassName(action)}.performBackendOperation",
        message: actionResult.error!.errorMessage,
        errorDetails: actionResult.error!.errorDetails,
        showSnackBar: true,
        tipDocument: null,
      );
      //
      executionUnitResult._setErrorInfo(
        errorInfo: errorInfo,
      );
      executionTrace.addInfo(
        codeId: "#045300",
        shortDesc:
            "The ${debugObjHtml(action)}.performBackendOperation() method was called with an error!",
        errorInfo: errorInfo,
      );
      return;
    }
    // No Error.
    executionTrace.addNonControllableCall(
      codeId: "#045400",
      caller: this,
      methodName: "_updateBlockSyncSessionState",
      suffixShortDesc: "",
      parameters: {
        "syncStrategyOnFullQueryMode":
            action.config.syncStrategyOnFullQueryMode,
        "syncStrategyOnPageableQueryMode":
            action.config.syncStrategyOnPageableQueryMode,
      },
    );
    //
    final List<ID> effectedItemIds = actionResult.data?.items ?? [];
    // Add Event.
    _updateBlockSyncSessionState(
      executionTrace: executionTrace,
      // BackendAction.
      eventSourceType: EventSourceType.special,
      requiresMaxSyncStrategy: false,
      //
      syncStrategyOnFullQueryMode: action.config.syncStrategyOnFullQueryMode,
      syncStrategyOnPageableQueryMode:
          action.config.syncStrategyOnPageableQueryMode,
      mainDataTypes: getDeclaredMainDataTypes().toList(),
      // TODO Review.
      extraDataTypes: [],
      effectedItemIds: effectedItemIds,
    );
    //
    // *new*
    //
    executionTrace.addBroadcastEvent(
      codeId: "#045500",
      shortDesc:
          "${debugObjHtml(this)} > Fire event after execute backend action.",
    );
    //
    __broadcastEventFromBlockToOtherShelves(
      executionTrace: executionTrace,
      eventType: EventType.mix,
      effectedItemIds: effectedItemIds,
    );
    //
    executionTrace.addNonControllableCall(
      codeId: "#045600",
      caller: this,
      methodName: "broadcastInternal",
      suffixShortDesc: "",
      parameters: {
        "effectiveItemIds": effectedItemIds,
      },
    );
    //
    executionTrace.addNonControllableCall(
      codeId: "#045900",
      caller: _EventDispatcher,
      methodName: "broadcastInternal",
      suffixShortDesc: "broadcast internal event",
    );
    //
    // IN: _unitBackendAction()
    // Broadcast Internal Events.
    //
    _EventDispatcher.broadcastInternal<ID>(
      eventType: EventType.mix,
      eventBlock: this,
      effectedItemIds: effectedItemIds,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  void __stopQueryWithFilterErrorCascade({
    required XBlock<ID, ITEM, ITEM_DETAIL, FORM_PATCH> thisXBlock,
    required BlockErrorInfo? blockErrorInfo,
  }) {
    __assertThisXBlock(thisXBlock);
    // thisXBlock.queryResult._setFilterError();

    final blockErrorOrigin = BlockErrorOrigin.filterModel;

    final fallbackDilemmaStrategy = FallbackDilemmaStrategy.preserveStableCache;

    final BlockDataState newBlockDataState =
        BlockQueryStateCalculator.calculateDataStateOnError(
      currentDataState: dataState,
      blockErrorOrigin: blockErrorOrigin,
      blockErrorInfo: blockErrorInfo,
      dilemmaStrategy: fallbackDilemmaStrategy,
    );

    _blockData._lastQueryResultState = ActionResultState.fail;
    _blockData._blockDataState = newBlockDataState;

    final List<XBlock> descendantXBlocks =
        thisXBlock.getDescendantXBlocks(sameFilterOnly: true);

    __stopDescendantQueryWithError(
      descendantXBlocks: descendantXBlocks,
      blockErrorOrigin: blockErrorOrigin.toCascadedOrigin(),
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  void __stopDescendantQueryWithError({
    required List<XBlock> descendantXBlocks,
    required BlockErrorOrigin blockErrorOrigin,
  }) {
    final fallbackDilemmaStrategy = FallbackDilemmaStrategy.preserveStableCache;

    for (final descendantXBlock in descendantXBlocks) {
      final descendantBlock = descendantXBlock.block;

      final descendantState =
          BlockQueryStateCalculator.calculateDataStateOnError(
        currentDataState: descendantBlock.dataState,
        blockErrorOrigin: blockErrorOrigin,
        blockErrorInfo: null,
        dilemmaStrategy: fallbackDilemmaStrategy,
      );
      descendantXBlock._queried = true;
      descendantBlock._blockData._lastQueryResultState = ActionResultState.fail;
      descendantBlock._blockData._setBlockDataState(
        newBlockDataState: descendantState,
      );
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  Future<ErrorInfo?> _processSaveActionRestResult({
    required ExecutionTrace executionTrace,
    required XBlock<ID, ITEM, ITEM_DETAIL, FORM_PATCH> thisXBlock,
    required bool isNew,
    required String callingClassName,
    required String calledMethodName,
    required ITEM? item,
    required ApiResult<ITEM_DETAIL> result,
  }) async {
    if (result.error != null) {
      ErrorInfo errorInfo = _handleRestError(
        shelf: shelf,
        methodName: calledMethodName,
        message: result.error!.errorMessage,
        errorDetails: result.error!.errorDetails,
        showSnackBar: true,
        tipDocument: null,
      );
      executionTrace.addInfo(
        codeId: "#016000",
        shortDesc:
            "The <b>$callingClassName.$calledMethodName()</b> method was called with an error.",
        errorInfo: errorInfo,
      );
      return errorInfo;
    }
    //
    showSavedSnackBar();
    //
    FILTER_CRITERIA? blockCurrentFilterCriteria = filterCriteria;
    if (blockCurrentFilterCriteria == null) {
      executionTrace.addInfo(
        codeId: "#016040",
        shortDesc: "Dev Error: TODO: @blockCurrentFilterCriteria is null!!",
      );
      // TODO-Review.
      return null;
    }
    bool broadcastExternalShelfEvent = false;
    final ITEM_DETAIL? savedItemDetail = result.data;
    //
    executionTrace.addInfo(
      codeId: "#016100",
      shortDesc: "Got @savedItemDetail: ${debugObjHtml(savedItemDetail)}.",
    );
    //
    final bool keepInList;
    if (savedItemDetail == null) {
      keepInList = false;
      if (isNew) {
        broadcastExternalShelfEvent = true;
      } else {
        broadcastExternalShelfEvent = true;
      }
    } else {
      broadcastExternalShelfEvent = true;
      //
      executionTrace.addControllableCall(
        codeId: "#016140",
        caller: this,
        methodName: "needToKeepItemInList",
        suffixShortDesc:
            "To decide whether to keep item ${debugObjHtml(savedItemDetail)} in the list or not..",
        parameters: {
          "parentBlockCurrentItem": parentBlockCurrentItemId,
          "filterCriteria": filterCriteria,
          "itemDetail": savedItemDetail,
        },
      );
      keepInList = needToKeepItemInList(
        parentBlockCurrentItemId: parentBlockCurrentItemId,
        filterCriteria: blockCurrentFilterCriteria,
        itemDetail: savedItemDetail,
      );
    }
    //
    final ID? effectedItemId;
    if (item != null) {
      effectedItemId = item.id;
    } else {
      effectedItemId = savedItemDetail?.id;
    }
    final List<ID> effectiveItemIds =
        effectedItemId == null ? [] : [effectedItemId];
    //
    if (broadcastExternalShelfEvent) {
      executionTrace.addSeparator();
      //
      executionTrace.addBroadcastEvent(
        codeId: "#016200",
        shortDesc:
            "${debugObjHtml(this)} > Save successful --> An event occurred --> checking if it should be broadcasted.",
      );
      __broadcastEventFromBlockToOtherShelves(
        executionTrace: executionTrace,
        eventType: isNew ? EventType.creation : EventType.update,
        effectedItemIds: effectiveItemIds,
      );
      //
      executionTrace.addSeparator();
    } else {}
    ITEM? siblingItem;
    //
    if (savedItemDetail != null && keepInList) {
      executionTrace.addInfo(
        codeId: "#016220",
        shortDesc: "Debug:",
        parameters: {
          "savedItemDetail": savedItemDetail,
          "keepInList": keepInList,
        },
      );
      executionTrace.addControllableCall(
        codeId: "#016240",
        caller: this,
        methodName: "convertItemDetailToItem",
        suffixShortDesc:
            "To convert ${debugObjHtml(savedItemDetail)} to ${_debugItemTypeHtml()}.",
      );
      ITEM refreshedItem = _convertItemDetailToItem(
        itemDetail: savedItemDetail,
      );
      executionTrace.addInfo(
        codeId: "#016280",
        shortDesc:
            "Insert or replace ${debugObjHtml(refreshedItem)} into the list.",
      );
      _blockData._insertOrReplaceItem(
        item: refreshedItem,
      );
      //
      final ID itemId = __getItemIdShowErr(refreshedItem, showErr: true);
      thisXBlock._addRecentLoadedItem(
        itemId: itemId,
        item: refreshedItem,
        itemDetail: savedItemDetail,
      );
      //
      executionTrace.addInfo(
        codeId: "#016320",
        shortDesc: "Set ${debugObjHtml(refreshedItem)} as current.",
      );
      blockCurrentItemModel._setCurrentDataAndItemDataState(
        id: itemId,
        itemDetail: savedItemDetail,
        item: refreshedItem,
      );
      //
      // Test Case [01c]. New Code:
      // Test Case [02b] - __test_form_cat_product02b_newCat.
      if (isNew) {
        executionTrace.addInfo(
          codeId: "#016360",
          shortDesc:
              "Just created an item -> clear data of all child blocks and set them to <b>pending</b>."
              "${_childBlocks.isEmpty ? '\n   ** No children -> Nothing to do!' : ''}",
        );
        _clearAllChildrenBlocksToPending(
          thisXBlock: thisXBlock,
        );
      }
      //
      final newForceType = FormLoadHint.force;
      //
      if (thisXBlock.xBlockCurrentItemModel.xBlockFormModel != null) {
        // Test Case [02a].
        formModel!._formModelStructure
            ._setInternalFormMode(InternalFormMode.edit);
        // IMPORTANT:
        thisXBlock.xBlockCurrentItemModel.xBlockFormModel!
            .setForceType(newForceType);

        executionTrace.addExecutionIntent(
          codeId: "#016400",
          owner: thisXBlock.xBlockCurrentItemModel.xBlockFormModel!.formModel,
          executionIntentType: FormModelDataLoadIntent,
          suffixShortDesc: "After Saving Form.",
        );
        thisXBlock.xBlockCurrentItemModel.xBlockFormModel!
            ._createAndSetFormModelExecutionIntentLoad();
      }
    }
    // savedItemDetail = null or !keepInList
    else {
      executionTrace.addInfo(
        codeId: "#016500",
        shortDesc: "Debug:",
        parameters: {
          "savedItemDetail": savedItemDetail,
          "keepInList": keepInList,
        },
      );
      ITEM? savedItem;
      if (savedItemDetail != null) {
        executionTrace.addControllableCall(
          codeId: "#016520",
          caller: this,
          methodName: "convertItemDetailToItem",
          suffixShortDesc:
              "To convert ${debugObjHtml(savedItemDetail)} to ${_debugItemTypeHtml()}.",
        );
        savedItem = _convertItemDetailToItem(
          itemDetail: savedItemDetail,
        );
      } else {
        savedItem = null;
      }
      final ITEM? removeItem = savedItem ?? currentItem;
      if (removeItem != null) {
        //
        // removeItem != null
        //
        bool isCurrent = isCurrentItem(removeItem);
        if (!isCurrent) {
          executionTrace.addInfo(
            codeId: "#016560",
            shortDesc:
                "${debugObjHtml(this)} --> remove the ${debugObjHtml(removeItem)} from the list. "
                "(*) This item is not current item.",
          );
          await _removeItemFromList(
            executionTrace: executionTrace,
            removeItem: removeItem,
          );
          return null;
        }
        //
        executionTrace.addControllableCall(
          codeId: "#016580",
          caller: this,
          methodName: "findSiblingItem",
          suffixShortDesc: "",
          parameters: {"item": removeItem},
        );
        //
        // Deleted current item ==> find sibling.
        //
        siblingItem = findSiblingItem(item: removeItem);
        //
        executionTrace.addInfo(
          codeId: "#016600",
          shortDesc:
              "${debugObjHtml(this)} --> remove the current item ${debugObjHtml(removeItem)}.",
        );
        // Remove Item (Current Item)
        await _removeItemFromList(
          executionTrace: executionTrace,
          removeItem: removeItem,
        );
        //
        executionTrace.addInfo(
          codeId: "#016620",
          shortDesc: "${debugObjHtml(this)} --> set current item to null.",
        );
        blockCurrentItemModel._setCurrentDataAndItemDataState(
          id: null,
          item: null,
          itemDetail: null,
        );
        //
        if (formModel != null) {
          executionTrace.addInfo(
            codeId: "#016660",
            shortDesc:
                "${debugObjHtml(formModel)} clear form data and set to <b>none</b>.",
          );
          // Clear Form:
          formModel!._clearDataWithDataState(
            formDataState: FormDataStateNone(),
          );
        }
        //
        executionTrace.addInfo(
          codeId: "#016700",
          shortDesc:
              "Clear data of all child blocks and set them to <b>none</b>."
              "${_childBlocks.isEmpty ? '\n   ** No children -> Nothing to do!' : ''}",
        );
        // TODO: Test cases.
        _clearAllChildrenBlocksToNone(
          thisXBlock: thisXBlock,
        );
      }
    }
    executionTrace.addNonControllableCall(
      codeId: "#016900",
      caller: _EventDispatcher,
      methodName: "broadcastInternal",
      suffixShortDesc: "broadcast internal event",
    );
    //
    // Process Internal Reaction (If Need).
    // IN: _processSaveActionRestResult()
    //
    _EventDispatcher.broadcastInternal<ID>(
      eventType: isNew ? EventType.creation : EventType.update,
      eventBlock: this,
      effectedItemIds: effectiveItemIds,
    );
    return null;
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Opens the diagnostic error viewer dialog reflecting either Block or Filter error payloads.
  @_RootMethodAnnotation()
  Future<void> showBlockErrorViewerDialog(BuildContext context) async {
    if (!hasError) return;

    final BlockErrorInfo? activeBlockErrorInfo = blockErrorInfo;

    if (activeBlockErrorInfo != null) {
      await BlockErrorViewerDialog.show(
        context: context,
        blockErrorInfo: activeBlockErrorInfo,
      );
      return;
    }
    final ErrorInfo? errorInfo = filterErrorInfo;
    if (errorInfo != null) {
      await ErrorViewerDialog.show(
        context: context,
        errorInfo: errorInfo,
      );
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Saves the form of this block by delegating directly to [formModel].
  ///
  /// Logs a [BlockFormSavePrecheck.noForm] error and displays an error snackbar
  /// if [formModel] is `null`.
  @_RootMethodAnnotation()
  Future<BlockFormSaveResult> saveForm() async {
    if (formModel == null) {
      final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
        ownerClassInstance: this,
        methodName: "saveForm",
        parameters: null,
        isLibMethod: true,
      );
      final actionable = Actionable<BlockFormSavePrecheck>.no(
        errCode: BlockFormSavePrecheck.noForm,
      );
      _addErrorLogActionable(
        executionTrace: executionTrace,
        traceStepCodeId: "#130100",
        prefixShortDesc: 'formModel == null',
        module: shelf,
        actionableFalse: actionable,
        showErrSnackBar: true,
        tipDocument: null,
      );
      return BlockFormSaveResult(precheck: actionable.errCode);
    }

    return await formModel!.saveForm();
  }

  /// Resets the form of this block to its initial state by delegating directly
  /// to [formModel].
  ///
  /// Logs a [BlockFormResetPrecheck.noForm] error and displays an error snackbar
  /// if [formModel] is `null`.
  @_RootMethodAnnotation()
  void resetForm() {
    if (formModel == null) {
      final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
        ownerClassInstance: this,
        methodName: "resetForm",
        parameters: null,
        isLibMethod: true,
      );
      final actionable = Actionable<BlockFormResetPrecheck>.no(
        errCode: BlockFormResetPrecheck.noForm,
      );
      _addErrorLogActionable(
        executionTrace: executionTrace,
        traceStepCodeId: "#130200",
        prefixShortDesc: 'formModel == null',
        module: shelf,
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

  /// Clears the active [currentItem], resetting the associated [formModel]
  /// and all descendant child blocks to their `none` state.
  @_RootMethodAnnotation()
  @_ReturnExecutionUnitResultMethodAnnotation()
  @_BlockClearCurrentItemAnnotation()
  Future<BlockClearCurrentItemResult<ID, ITEM, ITEM_DETAIL>>
      clearCurrentItem() async {
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "clearCurrentItem",
      parameters: null,
      isLibMethod: true,
    );

    executionTrace.addNonControllableCall(
      codeId: "#063000",
      caller: this,
      methodName: "checkBeforeClearCurrentItem",
      suffixShortDesc: "",
      parameters: {},
    );

    final Actionable<BlockClearCurrentItemPrecheck> actionable =
        checkBeforeClearCurrentItem();

    if (!actionable.yes) {
      _addErrorLogActionable(
        executionTrace: executionTrace,
        traceStepCodeId: "#063040",
        prefixShortDesc: 'checkBeforeClearCurrentItem()',
        module: shelf,
        actionableFalse: actionable,
        showErrSnackBar: true,
        tipDocument: null,
      );
      return BlockClearCurrentItemResult<ID, ITEM, ITEM_DETAIL>(
        precheck: actionable.errCode,
      );
    }

    executionTrace.addInfo(
      codeId: "#063100",
      shortDesc: "Creating <b>$_XShelfBlockClearCurrentItem</b>..",
    );
    final XShelf xShelf = _XShelfBlockClearCurrentItem(block: this);
    final thisXBlock = xShelf.findXBlockByName(name)
        as XBlock<ID, ITEM, ITEM_DETAIL, FORM_PATCH>;
    final BlockCurrentItemModelClearCurrentItemIntent<ID, ITEM, ITEM_DETAIL,
            FORM_PATCH> executionIntent =
        thisXBlock.xBlockCurrentItemModel
            ._createAndSetBlockCurrentItemModelExecutionIntentClearCurrentItem();

    FlutterArtist._rootQueue._addXRootQueueItem(xRootQueueItem: xShelf);
    await FlutterArtist.executor._executeExecutionUnitQueue();

    return executionIntent.result;
  }

  // ***************************************************************************
  // ***************************************************************************

  @_ReturnExecutionUnitResultMethodAnnotation()
  Future<BlockItemDeletionResult<ID, ITEM, ITEM_DETAIL>> __deleteItem({
    required ExecutionTrace executionTrace,
    required String methodName,
    required ITEM? item,
    required ErrCodeIfItemIsNull errCodeIfItemIsNull,
    bool errorIfItemNotInTheBlock = true,
  }) async {
    final bool checkAllowTrue = true;
    //
    executionTrace.addNonControllableCall(
      codeId: "#076000",
      caller: this,
      methodName: "checkBeforeDeleteItem",
      suffixShortDesc: "",
      parameters: {
        "checkAllow": checkAllowTrue,
        "item": item,
        "errCodeIfItemIsNull": errCodeIfItemIsNull,
        "errorIfItemNotInTheBlock": errorIfItemNotInTheBlock,
      },
    );

    // @Same-Code-Precheck-01
    Actionable<BlockItemDeletionPrecheck> actionable = checkBeforeDeleteItem(
      checkAllow: checkAllowTrue,
      item: item,
      errCodeIfItemIsNull: errCodeIfItemIsNull,
      errorIfItemNotInTheBlock: errorIfItemNotInTheBlock,
    );

    if (!actionable.yes) {
      debug._deletionErrorCount++;
      _addErrorLogActionable(
        executionTrace: executionTrace,
        traceStepCodeId: "#076400",
        prefixShortDesc: 'checkBeforeDeleteItem()',
        module: shelf,
        actionableFalse: actionable,
        showErrSnackBar: true,
        tipDocument: null,
      );
      return BlockItemDeletionResult<ID, ITEM, ITEM_DETAIL>(
        candidateItem: item,
        precheck: actionable.errCode,
        errorInfo: actionable.errorInfo,
      );
    }
    //
    BuildContext context = FlutterArtistCore.context;
    bool confirm = await showConfirmDeleteDialog(
      context: context,
      details: getClassName(item),
    );
    if (!confirm) {
      return BlockItemDeletionResult<ID, ITEM, ITEM_DETAIL>(
        candidateItem: item,
        precheck: BlockItemDeletionPrecheck.cancelled,
      );
    }
    //
    final XShelf xShelf = _XShelfBlockItemDeletion(block: this);
    //
    final thisXBlock = xShelf.findXBlockByName(name)
        as XBlock<ID, ITEM, ITEM_DETAIL, FORM_PATCH>;
    //
    executionTrace.addExecutionIntent(
      codeId: "#076600",
      owner: this,
      executionIntentType: BlockDeleteItemIntent,
      suffixShortDesc: "",
    );
    final BlockDeleteItemIntent<ID, ITEM, ITEM_DETAIL> executionIntent =
        thisXBlock._createAndSetBlockExecutionIntentDeleteItem(item: item!);

    FlutterArtist._rootQueue._addXRootQueueItem(xRootQueueItem: xShelf);
    await FlutterArtist.executor._executeExecutionUnitQueue();
    return executionIntent.result;
  }

  // ***************************************************************************
  // ***************************************************************************

  @_ReturnExecutionUnitResultMethodAnnotation()
  Future<BlockItemsDeletionResult<ID, ITEM, ITEM_DETAIL>> __deleteItems({
    required ExecutionTrace executionTrace,
    required String methodName,
    required List<ITEM> items,
    required bool stopIfError,
    bool errorIfItemNotInTheBlock = true,
  }) async {
    final List<ITEM> candidateDeleteItems =
        _blockData.moveCurrentItemToEndOfList(
      itemList: items,
    );
    final bool checkAllowTrue = true;

    executionTrace.addNonControllableCall(
      codeId: "#065000",
      caller: this,
      methodName: "checkBeforeDeleteItems",
      suffixShortDesc: "",
      parameters: {
        "checkAllow": checkAllowTrue,
        "items": candidateDeleteItems,
        "errorIfItemNotInTheBlock": errorIfItemNotInTheBlock,
      },
    );

    // @Same-Code-Precheck-01
    Actionable<BlockItemsDeletionPrecheck> actionable = checkBeforeDeleteItems(
      checkAllow: checkAllowTrue,
      errorIfItemNotInTheBlock: errorIfItemNotInTheBlock,
      items: candidateDeleteItems,
    );

    if (!actionable.yes) {
      debug._deletionErrorCount++;
      final ErrorInfo? errorInfo = _addErrorLogActionable(
        executionTrace: executionTrace,
        traceStepCodeId: "#065100",
        prefixShortDesc: 'checkBeforeDeleteItems()',
        module: shelf,
        actionableFalse: actionable,
        showErrSnackBar: true,
        tipDocument: null,
      );
      return BlockItemsDeletionResult<ID, ITEM, ITEM_DETAIL>(
        candidateItems: candidateDeleteItems,
        precheck: actionable.errCode,
        errorInfo: actionable.errorInfo,
      );
    }
    //
    BuildContext context = FlutterArtistCore.context;
    bool confirm = await showConfirmDeleteDialog(
      context: context,
      details: "Delete Multi Items",
    );
    if (!confirm) {
      executionTrace.addInfo(
        codeId: "#065200",
        shortDesc: "@confirm = <b>false</b> --> Cancelled!",
      );
      return BlockItemsDeletionResult<ID, ITEM, ITEM_DETAIL>(
        candidateItems: candidateDeleteItems,
        precheck: BlockItemsDeletionPrecheck.cancelled,
      );
    }
    //
    executionTrace.addInfo(
      codeId: "#065300",
      shortDesc: "Creating <b>$_XShelfBlockMultiItemDeletion</b>..",
    );
    final XShelf xShelf = _XShelfBlockMultiItemDeletion(block: this);
    //
    final thisXBlock = xShelf.findXBlockByName(name)
        as XBlock<ID, ITEM, ITEM_DETAIL, FORM_PATCH>;
    //
    final BlockDeleteItemsIntent<ID, ITEM, ITEM_DETAIL> executionIntent =
        thisXBlock._createAndSetBlockExecutionIntentDeleteItems(
      items: candidateDeleteItems,
      stopIfError: stopIfError,
    );
    //
    FlutterArtist._rootQueue._addXRootQueueItem(xRootQueueItem: xShelf);
    await FlutterArtist.executor._executeExecutionUnitQueue();
    //
    return executionIntent.result;
  }

  // ***************************************************************************
  // ***************************************************************************

  // ***************************************************************************
  // ***************************************************************************

  ///
  /// Clear and set block to "Pending State".
  ///
  @_RootMethodAnnotation()
  @_ReturnExecutionUnitResultMethodAnnotation()
  @_BlockClearItemsAnnotation()
  Future<BlockClearItemsResult<ID, ITEM, ITEM_DETAIL>> clearItems() async {
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "clear",
      parameters: {},
      isLibMethod: true,
    );
    executionTrace.addInfo(
      codeId: "#062000",
      shortDesc: "Check before clear the ${debugObjHtml(this)}...",
    );

    ///
    executionTrace.addNonControllableCall(
      codeId: "#062000",
      caller: this,
      methodName: "checkBeforeClearItems",
      suffixShortDesc: "",
      parameters: {},
    );
    // @Same-Code-Precheck-01
    Actionable<BlockClearItemsPrecheck> actionable = checkBeforeClearItems();
    //
    if (!actionable.yes) {
      // _createItemErrorCount++;
      final ErrorInfo? errorInfo = _addErrorLogActionable(
        executionTrace: executionTrace,
        traceStepCodeId: "#062100",
        prefixShortDesc: 'checkBeforeClearItems()',
        module: shelf,
        actionableFalse: actionable,
        showErrSnackBar: true,
        tipDocument: null,
      );
      return BlockClearItemsResult(
        precheck: actionable.errCode,
      );
    }
    //
    executionTrace.addInfo(
      codeId: "#062200",
      shortDesc: "Creating <b>$_XShelfBlockClearItems</b>.",
    );
    final XShelf xShelf = _XShelfBlockClearItems(block: this);
    final thisXBlock = xShelf.findXBlockByName(name)
        as XBlock<ID, ITEM, ITEM_DETAIL, FORM_PATCH>;
    final BlockClearItemsIntent<ID, ITEM, ITEM_DETAIL> executionIntent =
        thisXBlock._createAndSetBlockExecutionIntentClearItems();
    //
    FlutterArtist._rootQueue._addXRootQueueItem(xRootQueueItem: xShelf);
    await FlutterArtist.executor._executeExecutionUnitQueue();
    //
    return executionIntent.result;
  }

  // ***************************************************************************
  // ***************************************************************************

  ///
  /// Query the next page and replace the current items in the list.
  ///
  @override
  @_RootMethodAnnotation()
  @_BlockQueryNextPageAnnotation()
  @_ReturnExecutionUnitResultMethodAnnotation()
  Future<BlockQueryResult<ID, ITEM, ITEM_DETAIL>> queryNextPage({
    BlockAfterQueryDirective afterQueryDirective =
        BlockAfterQueryDirective.setAnItemAsCurrentIfNeed,
  }) async {
    if (filterModel != null && filterModel!.lockAddMoreQuery) {
      // IMPORTANT: Silently ignored as a no-op success.
      // Intentionally placed before CodeFlowLogger to suppress spurious
      // onChanged callbacks triggered during programmatic patchValue().
      return BlockQueryResult<ID, ITEM, ITEM_DETAIL>._();
    }
    //
    var qryMethod = BlockQryMethodName.queryNextPage;
    //
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "queryNextPage",
      parameters: {
        "afterQueryDirective": afterQueryDirective,
      },
      isLibMethod: true,
    );
    //
    return await __queryBlock(
      executionTrace: executionTrace,
      qryMethod: qryMethod,
      suggestedListUpdateStrategy: ListUpdateStrategy.replace,
      filterPatch: null,
      afterQueryDirective: afterQueryDirective,
      suggestedSelection: null,
      specifiedPageable: null,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  ///
  /// Query the previous page and replace the current items in the list.
  ///
  @override
  @_RootMethodAnnotation()
  @_ReturnExecutionUnitResultMethodAnnotation()
  @_BlockQueryPreviousPageAnnotation()
  Future<BlockQueryResult<ID, ITEM, ITEM_DETAIL>> queryPreviousPage({
    BlockAfterQueryDirective afterQueryDirective =
        BlockAfterQueryDirective.setAnItemAsCurrentIfNeed,
  }) async {
    if (filterModel != null && filterModel!.lockAddMoreQuery) {
      // IMPORTANT: Silently ignored as a no-op success.
      // Intentionally placed before CodeFlowLogger to suppress spurious
      // onChanged callbacks triggered during programmatic patchValue().
      return BlockQueryResult<ID, ITEM, ITEM_DETAIL>._();
    }
    //
    final qryMethod = BlockQryMethodName.queryPreviousPage;
    //
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "queryPreviousPage",
      parameters: {
        "afterQueryDirective": afterQueryDirective,
      },
      isLibMethod: true,
    );
    //
    return await __queryBlock(
      executionTrace: executionTrace,
      qryMethod: qryMethod,
      suggestedListUpdateStrategy: ListUpdateStrategy.replace,
      filterPatch: null,
      afterQueryDirective: afterQueryDirective,
      suggestedSelection: null,
      specifiedPageable: null,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  ///
  /// Query the next page and append to the current list of items.
  ///
  @override
  @_RootMethodAnnotation()
  @_BlockQueryMorePageAnnotation()
  @_ReturnExecutionUnitResultMethodAnnotation()
  Future<BlockQueryResult<ID, ITEM, ITEM_DETAIL>> queryMore({
    BlockAfterQueryDirective afterQueryDirective =
        BlockAfterQueryDirective.setAnItemAsCurrentIfNeed,
  }) async {
    if (filterModel != null && filterModel!.lockAddMoreQuery) {
      // IMPORTANT: Silently ignored as a no-op success.
      // Intentionally placed before CodeFlowLogger to suppress spurious
      // onChanged callbacks triggered during programmatic patchValue().
      return BlockQueryResult<ID, ITEM, ITEM_DETAIL>._();
    }
    //
    final qryMethod = BlockQryMethodName.queryMore;
    //
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "queryMore",
      parameters: {
        "afterQueryDirective": afterQueryDirective,
      },
      isLibMethod: true,
    );
    //
    return await __queryBlock(
      executionTrace: executionTrace,
      qryMethod: qryMethod,
      suggestedListUpdateStrategy: ListUpdateStrategy.merge,
      afterQueryDirective: afterQueryDirective,
      filterPatch: null,
      suggestedSelection: null,
      specifiedPageable: null,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Clears all items in the block while transitioning the block state to Fresh.
  ///
  /// This simulates a successful query that yields zero items without hitting
  /// the remote server or backend data source.
  ///
  /// Use [filterSyncDirective] to control how the associated [FilterModel]
  /// synchronizes its draft snapshot prior to clearing the items.
  @nonVirtual
  @_RootMethodAnnotation()
  @_ReturnExecutionUnitResultMethodAnnotation()
  Future<BlockQueryEmptyResult<ID, ITEM, ITEM_DETAIL>> queryEmpty({
    FILTER_PATCH? filterPatch,
    FilterSyncDirective filterSyncDirective = FilterSyncDirective.useCommitted,
  }) async {
    if (filterModel != null && filterModel!.lockAddMoreQuery) {
      // IMPORTANT: Silently ignored as a no-op success.
      // Intentionally placed before CodeFlowLogger to suppress spurious
      // onChanged callbacks triggered during programmatic patchValue().
      return BlockQueryEmptyResult<ID, ITEM, ITEM_DETAIL>._();
    }
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "queryEmpty",
      parameters: {
        "filterPatch": filterPatch,
        "filterSyncDirective": filterSyncDirective,
      },
      isLibMethod: true,
    );

    executionTrace.addNonControllableCall(
      codeId: "#117000",
      caller: this,
      methodName: "checkBeforeQueryEmpty",
      suffixShortDesc: "",
      parameters: {},
    );

    final Actionable<BlockQueryEmptyPrecheck> actionable =
        checkBeforeQueryEmpty();
    if (!actionable.yes) {
      _addErrorLogActionable(
        executionTrace: executionTrace,
        traceStepCodeId: "#117400",
        prefixShortDesc: 'checkBeforeQueryEmpty()',
        module: shelf,
        actionableFalse: actionable,
        showErrSnackBar: true,
        tipDocument: null,
      );
      return BlockQueryEmptyResult<ID, ITEM, ITEM_DETAIL>._precheckFail(
        precheck: actionable.errCode!,
      );
    }

    // Synchronize draft snapshot into committed realm according to directive
    if (filterModel != null) {
      filterModel!._applyFilterSyncDirective(
        filterSyncDirective: filterSyncDirective,
        filterPatch: filterPatch,
      );
    }

    return await __queryEmpty(
      executionTrace: executionTrace,
      filterPatch: filterPatch,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  ///
  ///
  /// Docs: [14739], [14811*].
  ///
  @override
  @nonVirtual
  @_RootMethodAnnotation()
  @_BlockQueryAnnotation()
  @_ReturnExecutionUnitResultMethodAnnotation()
  Future<BlockQueryResult<ID, ITEM, ITEM_DETAIL>> query({
    BlockAfterQueryDirective afterQueryDirective =
        BlockAfterQueryDirective.setAnItemAsCurrentIfNeed,
    FILTER_PATCH? filterPatch,
    SuggestedSelection? suggestedSelection,
    Pageable? pageable,
    FilterSyncDirective filterSyncDirective = FilterSyncDirective.useCommitted,
  }) async {
    if (filterModel != null && filterModel!.lockAddMoreQuery) {
      // IMPORTANT: Silently ignored as a no-op success.
      // Intentionally placed before CodeFlowLogger to suppress spurious
      // onChanged callbacks triggered during programmatic patchValue().
      return BlockQueryResult<ID, ITEM, ITEM_DETAIL>._();
    }
    //
    final suggestedListUpdateStrategy = ListUpdateStrategy.replace;

    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "query",
      parameters: {
        "afterQueryDirective": afterQueryDirective,
        "suggestedListUpdateStrategy": suggestedListUpdateStrategy,
        "filterPatch": filterPatch,
        "suggestedSelection": suggestedSelection,
        "pageable": pageable,
      },
      isLibMethod: true,
    );
    if (filterModel != null) {
      filterModel!._applyFilterSyncDirective(
        filterSyncDirective: filterSyncDirective,
        filterPatch: filterPatch,
      );
    }
    //
    final qryMethod = BlockQryMethodName.query;
    //
    return await __queryBlock(
      executionTrace: executionTrace,
      qryMethod: qryMethod,
      suggestedListUpdateStrategy: suggestedListUpdateStrategy,
      afterQueryDirective: afterQueryDirective,
      filterPatch: filterPatch,
      suggestedSelection: suggestedSelection,
      specifiedPageable: pageable,
    );
  }

  // ***************************************************************************
  // ***************************************************************************
  // ***************************************************************************

  ID __getItemIdShowErr(ITEM item, {required bool showErr}) {
    try {
      ID id = _getItemIdInternal(item);
      return id;
    } catch (e, stackTrace) {
      if (showErr) {
        _handleError(
          module: shelf,
          methodName: "performLoadItemDetailById",
          error: e,
          stackTrace: stackTrace,
          showSnackBar: true,
          tipDocument: null,
        );
      }
      rethrow;
    }
  }

  // ***************************************************************************
  // ***************************************************************************
  // ***************************************************************************

  ID _getItemIdInternal(ITEM item) {
    return item.id;
  }

  // ***************************************************************************
  // ***************************************************************************

  @AbstractMethodAnnotation()
  Future<ApiResult<void>> performDeleteItemById({
    required ID itemId,
  });

  // ***************************************************************************
  // ***************************************************************************

  @AbstractMethodAnnotation()
  Future<ApiResult<ITEM_DETAIL>> performLoadItemDetailById({
    required ID itemId,
  });

  // ***************************************************************************
  // ***************************************************************************

  @AbstractMethodAnnotation()
  ITEM convertItemDetailToItem({required ITEM_DETAIL itemDetail});

  // ***************************************************************************
  // ***************************************************************************

  // ***************************************************************************
  // ***************************************************************************

  @Deprecated(
    'No longer invoked by the framework. Will be removed in Phase 2.',
  )
  FORM_PATCH buildFormPatch({
    required Object? parentBlockCurrentItem,
    required FILTER_CRITERIA filterCriteria,
  }) {
    throw UnimplementedError('buildFormPatch is deprecated.');
  }

  // ***************************************************************************
  // ***************************************************************************

  FormPatch? _buildDefaultCreationFormPatch(
    ExecutionTrace executionTrace,
  ) {
    try {
      final FILTER_CRITERIA? currentFilterCriteria = filterCriteria;

      if (currentFilterCriteria == null) {
        throw AppError(errorMessage: "FilterCriteria is null");
      }
      executionTrace.addControllableCall(
        codeId: "#005000",
        caller: this,
        methodName: "buildDefaultCreationFormPatch",
        suffixShortDesc: "",
        parameters: {
          "filterCriteria": filterCriteria,
        },
      );
      final ancestorContext = BlockAncestorContext(currentBlock: this);

      return buildDefaultCreationFormPatch(
        ancestorContext: ancestorContext,
        filterCriteria: currentFilterCriteria,
      );
    } catch (e, stackTrace) {
      final ErrorInfo errorInfo = _handleError(
        module: shelf,
        methodName: "buildDefaultCreationFormPatch",
        error: e,
        stackTrace: stackTrace,
        showSnackBar: true,
        tipDocument: TipDocument.blockCreationPreset,
      );
      executionTrace.addInfo(
        codeId: "#005020",
        shortDesc:
            "The ${debugObjHtml(this)}.buildDefaultCreationFormPatch() method was called with an error!",
        errorInfo: errorInfo,
      );
      return null;
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Builds a default [FormPatch] when [prepareFormToCreateItem] is invoked
  /// without an explicit [formPatch] (e.g., from [BlockControlBar]).
  ///
  /// Synchronous and in-memory execution. Returns `null` by default.
  FormPatch? buildDefaultCreationFormPatch({
    required BlockAncestorContext ancestorContext,
    required FILTER_CRITERIA filterCriteria,
  }) {
    return null;
  }

  @Deprecated(
    'Use buildDefaultCreationFormPatch() returning FormPatch? instead. Will be removed in Phase 2.',
  )
  CREATION_PRESET buildCreationPreset({
    required BlockAncestorContext ancestorContext,
    required FILTER_CRITERIA filterCriteria,
  }) {
    throw UnimplementedError('buildCreationPreset is deprecated.');
  }

  // ***************************************************************************
  // ***************************************************************************

  FORM_PATCH __buildFormPatch(ExecutionTrace executionTrace) {
    final Object? parentBlockCurrentItem = parent?.currentItem;
    final FILTER_CRITERIA? currentFilterCriteria = filterCriteria;

    if (currentFilterCriteria == null) {
      // Test Case: [01c]
      // Make sure never get this error.
      throw AppError(errorMessage: "FilterCriteria is null");
    }
    executionTrace.addControllableCall(
      codeId: "#005100",
      caller: this,
      methodName: "buildFormPatch",
      suffixShortDesc: "",
      parameters: {
        "parentBlockCurrentItem": parentBlockCurrentItem,
        "filterCriteria": currentFilterCriteria,
      },
    );
    return buildFormPatch(
      parentBlockCurrentItem: parentBlockCurrentItem,
      filterCriteria: currentFilterCriteria,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  CREATION_PRESET? _buildCreationPreset(
    ExecutionTrace executionTrace,
  ) {
    try {
      final FILTER_CRITERIA? currentFilterCriteria = filterCriteria;

      if (currentFilterCriteria == null) {
        // TODO: Test Cases.
        // Make sure never get this error.
        throw AppError(errorMessage: "FilterCriteria is null");
      }
      executionTrace.addControllableCall(
        codeId: "#005000",
        caller: this,
        methodName: "buildCreationPreset",
        suffixShortDesc: "",
        parameters: {
          "filterCriteria": filterCriteria,
        },
      );
      final ancestorContext = BlockAncestorContext(currentBlock: this);

      return buildCreationPreset(
        ancestorContext: ancestorContext,
        filterCriteria: currentFilterCriteria,
      );
    } catch (e, stackTrace) {
      final ErrorInfo errorInfo = _handleError(
        module: shelf,
        methodName: "buildCreationPreset",
        error: e,
        stackTrace: stackTrace,
        showSnackBar: true,
        tipDocument: TipDocument.blockCreationPreset,
      );
      executionTrace.addInfo(
        codeId: "#005020",
        shortDesc:
            "The ${debugObjHtml(this)}.buildCreationPreset() method was called with an error!",
        errorInfo: errorInfo,
      );
      return null;
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  @AbstractMethodAnnotation()
  bool needToKeepItemInList({
    required Object? parentBlockCurrentItemId,
    required FILTER_CRITERIA filterCriteria,
    required ITEM_DETAIL itemDetail,
  });

  // ***************************************************************************
  // ***************************************************************************

  ///
  /// This method is called for each ITEM in the list you just queried
  /// to ensure that it actually matches the current item of the parent Block.
  /// If it doesn't match, it will be removed from this Block's list.
  ///
  /// If you don't care about this method, you can simply set BlockConfig.enforceParentLinkConstraint = true.
  ///
  @AbstractMethodAnnotation()
  Object resolveParentBlockItemId({required ITEM item}) {
    throw UnimplementedError(
        'The resolveParentBlockItemId() method must be implemented when config.enforceParentLinkConstraint is true '
        'to determine the parent reference of each item.');
  }

  // ***************************************************************************
  // ***************************************************************************

  @AbstractMethodAnnotation()
  int? specifyItemIndexToSetAsCurrent() {
    return null;
  }

  // ***************************************************************************
  // ************* API METHOD **************************************************
  // ***************************************************************************

  /// Executes the native, full-scale database query sequence for this Block.
  ///
  /// This method is responsible for communicating with the remote API to fetch either
  /// a segmented page of data or the entire collection of records depending on the active
  /// query mode.
  ///
  /// ### Parameters:
  /// * [parentBlockCurrentItem] - Represents the parent node context, mapped directly
  ///   from `parentBlock.currentItem`. Used to establish nested relationships (e.g., retrieving
  ///   contributors linked strictly to a specific project ID).
  /// * [filterCriteria] - Mapped from `filterModel.filterCriteria`. Upon a successful
  ///   network response, this state is officially assigned to the Block's internal `filterCriteria`.
  /// * [sortableCriteria] - Evaluated at runtime using the resolution chain:
  ///   `serverSideSortModel?.sortableCriteria ?? SortableCriteria._empty()`.
  /// * [pageable] - Controls the viewport boundaries.
  ///   * **Strict Constraint**: This parameter is **guaranteed to be null** when the system
  ///     is operating in [BlockNativeQueryMode.fullQuery] to instruct the server to skip partitioning.
  ///   * This parameter is **guaranteed to be non-null** when operating in [BlockNativeQueryMode.pageableQuery],
  ///     containing the index and size limits for page segmenting.
  ///
  /// ### Configuration & Runtime Usage:
  /// * Developers can configure the initial query behavior (`BlockNativeQueryMode`)
  ///   directly inside the [BlockConfig].
  /// * **Runtime Resolution**:
  ///   * Retrieve the currently active query mode via the property: `block.nativeQueryMode`.
  ///   * Retrieve the pageable configuration used in the last query execution via the property: `block.pageable`.
  @AbstractMethodAnnotation()
  Future<ApiResult<PageData<ITEM>?>> performQuery({
    required Object? parentBlockCurrentItem,
    required FILTER_CRITERIA filterCriteria,
    required SortableCriteria sortableCriteria,
    required Pageable? pageable,
  });

  /// Retrieves a specific subset of full entities matching the provided sequence of unique identifiers.
  ///
  /// Unlike [performQuery], which is bound by pagination or global filters, this method is targeted,
  /// serving as the core engine for post-mutation viewport synchronization.
  ///
  /// ### Parameters:
  /// * [parentBlockCurrentItem] - Mapped directly from `parentBlock.currentItem`. Used to
  ///   ensure scope boundaries are maintained even during direct ID lookups.
  /// * [filterCriteria] - Mapped from `filterModel.filterCriteria`. Handed over to guarantee
  ///   the fetched items still align with the currently applied search context.
  /// * [sortableCriteria] - Evaluated at runtime using:
  ///   `serverSideSortModel?.sortableCriteria ?? SortableCriteria._empty()`.
  /// * [itemIds] - A strict collection of [ID]s to pull from the server.
  ///   * This list represents the precise footprint of entities that were created, modified, or
  ///     needs to be reconciled following a backend mutation.
  ///   * *Note*: For a comprehensive understanding of how [itemIds] are gathered, processed, and
  ///     how they dictate the final viewport merge strategies, please refer to the detailed
  ///     specifications in the **[BlockBackendAction]** and **[BlockViewportSyncConfig]** documentation.
  @AbstractMethodAnnotation()
  Future<ApiResult<ListData<ITEM>?>> performQueryByItemIds({
    required Object? parentBlockCurrentItem,
    required FILTER_CRITERIA filterCriteria,
    required SortableCriteria sortableCriteria,
    required List<ID> itemIds,
  });

  // ***************************************************************************
  // ***************************************************************************

  @OverridableMethodAnnotation()
  void setChildrenForParent({
    required Object currentItemOfParentBlock,
    required List<ITEM> items,
  }) {
    // Override if need.
  }

  // ***************************************************************************
  // ***************************************************************************

  ITEM _convertItemDetailToItem({required ITEM_DETAIL itemDetail}) {
    return convertItemDetailToItem(itemDetail: itemDetail);
  }

  // ***************************************************************************
  // ***************************************************************************

  // void __setChildrenForParent() {
  //   try {
  //     Object? itemParent = parent?.currentItemDetail;
  //     if (itemParent != null && dataState == DataState.loaded) {
  //       setChildrenForParent(
  //         currentItemOfParentBlock: itemParent,
  //         items: items,
  //       );
  //     }
  //   } catch (e, stackTrace) {
  //     print(stackTrace);
  //   }
  //   for (var childBlock in _childBlocks) {
  //     childBlock.__setChildrenForParent();
  //   }
  // }

  // ***************************************************************************
  // ***************************************************************************

  ///
  /// Remove this item from Interface because it no longer exists on the server
  ///
  Future<void> _removeItemFromList({
    required ExecutionTrace executionTrace,
    required ITEM removeItem,
  }) async {
    _blockData._removeItem(removeItem: removeItem);
    //
    executionTrace.addInfo(
      codeId: "#043000",
      shortDesc: "Update <b>BlockItemsView</b>...",
    );
    ui.refreshItemsViewsOnly();
  }

  // ***************************************************************************
  // ***************************************************************************

  bool get hasCurrentItem {
    return currentItemDetail != null;
  }

  // ***************************************************************************
  // ***************************************************************************

  @_RootMethodAnnotation()
  @_BlockBackendActionAnnotation()
  @_ReturnExecutionUnitResultMethodAnnotation()
  Future<BlockBackendActionResult<ID, ITEM, ITEM_DETAIL>> executeBackendAction({
    FILTER_PATCH? filterPatch,
    required BlockBackendAction<ID> action,
  }) async {
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "executeBackendAction",
      parameters: null,
      isLibMethod: true,
    );
    //
    final bool checkAllowTrue = true;
    //
    executionTrace.addNonControllableCall(
      codeId: "#071000",
      caller: this,
      methodName: "checkBeforeExecuteBackendAction",
      suffixShortDesc: "",
      parameters: {
        "action": action,
        "checkAllow": checkAllowTrue,
      },
      tipDocument: TipDocument.canDoAction,
    );
    //
    // @Same-Code-Precheck-01
    //
    final Actionable<BlockBackendActionPrecheck> actionable =
        checkBeforeExecuteBackendAction(
      action: action,
      checkAllow: checkAllowTrue,
    );
    if (!actionable.yes) {
      // _createItemErrorCount++;
      _addErrorLogActionable(
        executionTrace: executionTrace,
        traceStepCodeId: "#071200",
        prefixShortDesc: 'checkBeforeExecuteBackendAction()',
        module: shelf,
        actionableFalse: actionable,
        showErrSnackBar: true,
        tipDocument: null,
      );
      return BlockBackendActionResult(
        precheck: actionable.errCode,
        errorInfo: actionable.errorInfo,
      );
    }
    //
    // Confirmation:
    //
    bool confirm = true;
    if (action.needToConfirm) {
      confirm = await _showActionConfirmation(
        shelf: shelf,
        defaultConfirmation: action.defaultConfirmation,
        customConfirmation: action.createCustomConfirmation(),
      );
    }
    //
    if (!confirm) {
      return BlockBackendActionResult(
        precheck: BlockBackendActionPrecheck.cancelled,
      );
    }
    //
    final viewportSyncStrategy =
        BlockViewportSyncStrategy.resolveViewportSyncStrategy2(
      nativeQueryMode: nativeQueryMode,
      backendIntentInFullQueryMode: action.config.syncStrategyOnFullQueryMode,
      backendIntentInPageableQueryMode:
          action.config.syncStrategyOnPageableQueryMode,
      syncConfig: effectiveConfig.viewportSyncConfig,
    );
    executionTrace.addInfo(
      codeId: "#071300",
      shortDesc: "Resolved viewportSyncStrategy: $viewportSyncStrategy",
    );
    //
    final XShelf xShelf = _XShelfBlockBackendActionExecution(
      block: this,
      filterPatch: filterPatch,
      viewportSyncStrategy: viewportSyncStrategy,
    );
    //
    final thisXBlock = xShelf.findXBlockByName(name)
        as XBlock<ID, ITEM, ITEM_DETAIL, FORM_PATCH>;
    //
    executionTrace.addExecutionIntent(
      codeId: "#071400",
      owner: this,
      executionIntentType: BlockBackendActionIntent,
      suffixShortDesc: "",
    );
    final BlockBackendActionIntent<ID, ITEM, ITEM_DETAIL> executionIntent =
        thisXBlock._createAndSetBackendAction(action: action);

    FlutterArtist._rootQueue._addXRootQueueItem(xRootQueueItem: xShelf);
    await FlutterArtist.executor._executeExecutionUnitQueue();
    return executionIntent.result;
  }

  // ***************************************************************************
  // ***************************************************************************

  @_RootMethodAnnotation()
  @_ReturnExecutionUnitResultMethodAnnotation()
  @_BlockQuickItemCreationActionAnnotation()
  Future<BlockQuickItemCreationResult<ID, ITEM, ITEM_DETAIL>>
      executeQuickItemCreationAction({
    required BlockQuickItemCreationAction<ID, ITEM, ITEM_DETAIL> action,
  }) async {
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "executeQuickItemCreationAction",
      parameters: {
        "action": action,
      },
      isLibMethod: true,
    );
    //
    final bool checkAllowTrue = true;
    //
    executionTrace.addNonControllableCall(
      codeId: "#073000",
      caller: this,
      methodName: "checkBeforeQuickCreateItem",
      suffixShortDesc: "",
      parameters: {
        "action": action,
        "checkAllow": checkAllowTrue,
      },
      tipDocument: TipDocument.canDoAction,
    );
    //
    // @Same-Code-Precheck-01
    //
    final Actionable<BlockQuickItemCreationPrecheck> actionable =
        checkBeforeQuickCreateItem(
      action: action,
      checkAllow: checkAllowTrue,
    );
    if (!actionable.yes) {
      // _refreshErrorCount++;
      _addErrorLogActionable(
        executionTrace: executionTrace,
        traceStepCodeId: "#073040",
        prefixShortDesc: 'checkBeforeQuickCreateItem()',
        module: shelf,
        actionableFalse: actionable,
        showErrSnackBar: true,
        tipDocument: null,
      );
      return BlockQuickItemCreationResult(
        precheck: actionable.errCode,
        errorInfo: actionable.errorInfo,
      );
    }
    //
    // Confirmation:
    //
    bool confirm = true;
    if (action.needToConfirm) {
      confirm = await _showActionConfirmation(
        shelf: shelf,
        defaultConfirmation: action.defaultConfirmation,
        customConfirmation: action.createCustomConfirmation(),
      );
    }
    if (!confirm) {
      return BlockQuickItemCreationResult(
        precheck: BlockQuickItemCreationPrecheck.cancelled,
      );
    }
    //
    final XShelf xShelf = _XShelfBlockQuickItemCreation(block: this);
    //
    final thisXBlock = xShelf.findXBlockByName(name)
        as XBlock<ID, ITEM, ITEM_DETAIL, FORM_PATCH>;
    //
    executionTrace.addExecutionIntent(
      codeId: "#073340",
      owner: this,
      executionIntentType: BlockQuickItemCreationAction,
      suffixShortDesc: "",
    );

    final BlockQuickItemCreationIntent<ID, ITEM, ITEM_DETAIL> executionIntent =
        thisXBlock._createAndSetBlockQuickItemCreation(action: action);
    FlutterArtist._rootQueue._addXRootQueueItem(xRootQueueItem: xShelf);
    await FlutterArtist.executor._executeExecutionUnitQueue();
    return executionIntent.result;
  }

  // ***************************************************************************
  // ***************************************************************************

  @_RootMethodAnnotation()
  @_ReturnExecutionUnitResultMethodAnnotation()
  @_BlockQuickItemUpdateActionAnnotation()
  Future<BlockQuickItemUpdateResult<ID, ITEM, ITEM_DETAIL>>
      executeQuickItemUpdateAction({
    required BlockQuickItemUpdateAction<ID, ITEM, ITEM_DETAIL> action,
  }) async {
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "executeQuickItemUpdateAction",
      parameters: {
        "action": action,
      },
      isLibMethod: true,
    );
    //
    final bool checkAllowTrue = true;
    //
    executionTrace.addNonControllableCall(
      codeId: "#072000",
      caller: this,
      methodName: "checkBeforeQuickUpdateItem",
      suffixShortDesc: "",
      parameters: {
        "action": action,
        "item": action.item,
        "checkAllow": checkAllowTrue,
        "errorIfItemNotInTheBlock": action.config.errorIfItemNotInTheBlock,
      },
      tipDocument: TipDocument.canDoAction,
    );

    // @Same-Code-Precheck-01
    final Actionable<BlockQuickItemUpdatePrecheck> actionable =
        checkBeforeQuickUpdateItem(
      action: action,
      checkAllow: checkAllowTrue,
    );

    //
    if (!actionable.yes) {
      // _createItemErrorCount++;
      _addErrorLogActionable(
        executionTrace: executionTrace,
        traceStepCodeId: "#072040",
        prefixShortDesc: 'checkBeforeQuickUpdateItem()',
        module: shelf,
        actionableFalse: actionable,
        showErrSnackBar: true,
        tipDocument: null,
      );
      return BlockQuickItemUpdateResult(
        precheck: actionable.errCode,
        errorInfo: actionable.errorInfo,
      );
    }
    //
    // Confirmation:
    //
    bool confirm = true;
    if (action.needToConfirm) {
      confirm = await _showActionConfirmation(
        shelf: shelf,
        defaultConfirmation: action.defaultConfirmation,
        customConfirmation: action.createCustomConfirmation(),
      );
    }
    if (!confirm) {
      return BlockQuickItemUpdateResult(
        precheck: BlockQuickItemUpdatePrecheck.cancelled,
      );
    }
    //
    final XShelf xShelf = _XShelfBlockQuickItemUpdate(block: this);
    //
    final thisXBlock = xShelf.findXBlockByName(name)
        as XBlock<ID, ITEM, ITEM_DETAIL, FORM_PATCH>;
    //
    executionTrace.addExecutionIntent(
      codeId: "#072340",
      owner: this,
      executionIntentType: BlockQuickItemUpdateIntent,
      suffixShortDesc: "",
    );
    final BlockQuickItemUpdateIntent<ID, ITEM, ITEM_DETAIL> executionIntent =
        thisXBlock._createAndSetBlockQuickItemUpdate(action: action);

    FlutterArtist._rootQueue._addXRootQueueItem(xRootQueueItem: xShelf);
    await FlutterArtist.executor._executeExecutionUnitQueue();
    return executionIntent.result;
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Refreshes the active [currentItem] detail from the backend.
  ///
  /// When [formContextAvailability] is [FormContextAvailability.assumeAvailable],
  /// the form model (if configured) is also
  /// synchronized as if a [BlockFormView] were actively visible.
  @_RootMethodAnnotation()
  @_ReturnExecutionUnitResultMethodAnnotation()
  @_BlockRefreshCurrentItemAnnotation()
  Future<BlockRefreshCurrentItemResult<ID, ITEM, ITEM_DETAIL>>
      refreshCurrentItem({
    FormContextAvailability formContextAvailability =
        FormContextAvailability.auto,
  }) async {
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "refreshCurrentItem",
      parameters: {
        "formContextAvailability": formContextAvailability,
      },
      isLibMethod: true,
    );
    return await blockCurrentItemModel.__refreshCurrentItem(
      executionTrace: executionTrace,
      formContextAvailability: formContextAvailability,
    );
  }

  // ***************************************************************************

  @_RootMethodAnnotation()
  @_ReturnExecutionUnitResultMethodAnnotation()
  @_BlockSetItemAsCurrentAnnotation()
  Future<BlockSetCurrentItemResult<ID, ITEM, ITEM_DETAIL>>
      refreshItemAndSetAsCurrent({
    required ITEM item,
    FormContextAvailability formContextAvailability =
        FormContextAvailability.auto,
  }) async {
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "refreshItemAndSetAsCurrent",
      parameters: {
        "item": item,
        "formContextAvailability": formContextAvailability,
      },
      isLibMethod: true,
    );
    return await blockCurrentItemModel.__refreshItemAndSetAsCurrent(
      executionTrace: executionTrace,
      methodName: "refreshItemAndSetAsCurrent",
      item: item,
      errCodeIfItemIsNull: ErrCodeIfItemIsNull.invalidTarget,
      forceLoadItem: true,
      formContextAvailability: formContextAvailability,
    );
  }

  // ***************************************************************************

  @_RootMethodAnnotation()
  @_ReturnExecutionUnitResultMethodAnnotation()
  @_BlockSelectFirstItemAsCurrentAnnotation()
  Future<BlockSetCurrentItemResult<ID, ITEM, ITEM_DETAIL>>
      refreshFirstItemAndSetAsCurrent({
    FormContextAvailability formContextAvailability =
        FormContextAvailability.auto,
  }) async {
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "refreshFirstItemAndSetAsCurrent",
      parameters: {
        "formContextAvailability": formContextAvailability,
      },
      isLibMethod: true,
    );
    return await blockCurrentItemModel.__refreshItemAndSetAsCurrent(
      executionTrace: executionTrace,
      methodName: "refreshFirstItemAndSetAsCurrent",
      item: firstItem,
      errCodeIfItemIsNull: ErrCodeIfItemIsNull.noTarget,
      forceLoadItem: true,
      formContextAvailability: formContextAvailability,
    );
  }

  // ***************************************************************************

  @_RootMethodAnnotation()
  @_ReturnExecutionUnitResultMethodAnnotation()
  @_BlockSetItemAsCurrentAnnotation()
  Future<BlockSetCurrentItemResult<ID, ITEM, ITEM_DETAIL>>
      refreshLastItemAndSetAsCurrent({
    FormContextAvailability formContextAvailability =
        FormContextAvailability.auto,
  }) async {
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "refreshLastItemAndSetAsCurrent",
      parameters: {
        "formContextAvailability": formContextAvailability,
      },
      isLibMethod: true,
    );
    return await blockCurrentItemModel.__refreshItemAndSetAsCurrent(
      executionTrace: executionTrace,
      methodName: "refreshLastItemAndSetAsCurrent",
      item: lastItem,
      errCodeIfItemIsNull: ErrCodeIfItemIsNull.noTarget,
      forceLoadItem: true,
      formContextAvailability: formContextAvailability,
    );
  }

  // ***************************************************************************

  @_RootMethodAnnotation()
  @_ReturnExecutionUnitResultMethodAnnotation()
  @_BlockSelectNextItemAsCurrentAnnotation()
  Future<BlockSetCurrentItemResult<ID, ITEM, ITEM_DETAIL>>
      refreshNextItemAndSetAsCurrent({
    FormContextAvailability formContextAvailability =
        FormContextAvailability.auto,
  }) async {
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "refreshNextItemAndSetAsCurrent",
      parameters: {
        "formContextAvailability": formContextAvailability,
      },
      isLibMethod: true,
    );
    final ITEM? nextItem = nextSiblingItem;
    return await blockCurrentItemModel.__refreshItemAndSetAsCurrent(
      executionTrace: executionTrace,
      methodName: "refreshNextItemAndSetAsCurrent",
      item: nextItem,
      errCodeIfItemIsNull: ErrCodeIfItemIsNull.noTarget,
      forceLoadItem: true,
      formContextAvailability: formContextAvailability,
    );
  }

  // ***************************************************************************

  @_RootMethodAnnotation()
  @_ReturnExecutionUnitResultMethodAnnotation()
  @_BlockSelectPreviousItemAsCurrentAnnotation()
  Future<BlockSetCurrentItemResult<ID, ITEM, ITEM_DETAIL>>
      refreshPreviousItemAndSetAsCurrent({
    FormContextAvailability formContextAvailability =
        FormContextAvailability.auto,
  }) async {
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "refreshPreviousItemAndSetAsCurrent",
      parameters: {
        "formContextAvailability": formContextAvailability,
      },
      isLibMethod: true,
    );
    final ITEM? previousItem = previousSiblingItem;
    return await blockCurrentItemModel.__refreshItemAndSetAsCurrent(
      executionTrace: executionTrace,
      methodName: "refreshPreviousItemAndSetAsCurrent",
      item: previousItem,
      errCodeIfItemIsNull: ErrCodeIfItemIsNull.noTarget,
      forceLoadItem: true,
      formContextAvailability: formContextAvailability,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Prepares the block's [formModel] to edit the active [currentItem].
  ///
  /// When [forceReload] is `false` (default), reuses the already loaded-fresh
  /// item detail and form data if available and moves focus directly to the form.
  /// When [forceReload] is `true`, forces a fresh reload of both [currentItemDetail]
  /// and [formModel] from the backend.
  @_RootMethodAnnotation()
  @_ReturnExecutionUnitResultMethodAnnotation()
  Future<BlockPrepareItemEditResult<ID, ITEM, ITEM_DETAIL>>
      prepareFormToEditCurrentItem({
    bool forceReload = false,
  }) async {
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "prepareFormToEditCurrentItem",
      parameters: {
        "forceReload": forceReload,
      },
      isLibMethod: true,
    );
    return await blockCurrentItemModel.__prepareFormToEditCurrentItem(
      executionTrace: executionTrace,
      forceReload: forceReload,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  ///
  /// Prepare to create an item in a Form.
  ///
  ///
  /// Prepare to create an item in a Form.
  ///
  @_RootMethodAnnotation()
  @_ReturnExecutionUnitResultMethodAnnotation()
  @_BlockPrepareFormToCreateItemAnnotation()
  Future<BlockPrepareItemCreationResult<ID, ITEM, ITEM_DETAIL>>
      prepareFormToCreateItem({
    FormPatch? formPatch,
    bool initDirty = false,
  }) async {
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "prepareFormToCreateItem",
      parameters: {
        "formPatch": formPatch,
        "initDirty": initDirty,
      },
      isLibMethod: true,
    );
    //
    final bool checkAllowTrue = true;
    //
    executionTrace.addNonControllableCall(
      codeId: "#077000",
      caller: this,
      methodName: "checkBeforeCreateItemOnForm",
      suffixShortDesc: "",
      parameters: {
        "checkAllow": checkAllowTrue,
      },
    );
    // @Same-Code-Precheck-01
    Actionable<BlockItemCreationPrecheck> actionable =
        checkBeforeCreateItemOnForm(
      checkAllow: checkAllowTrue,
    );
    if (!actionable.yes) {
      _addErrorLogActionable(
        executionTrace: executionTrace,
        traceStepCodeId: "#077040",
        prefixShortDesc: 'checkBeforeCreateItemOnForm()',
        module: shelf,
        actionableFalse: actionable,
        showErrSnackBar: true,
        tipDocument: null,
      );
      return BlockPrepareItemCreationResult(
        precheck: actionable.errCode,
        errorInfo: actionable.errorInfo,
      );
    }
    //
    formPatch?.formAction = FormAction.create;
    //
    final XShelf xShelf = _XShelfPrepareFormToCreateItem(block: this);
    final thisXBlock = xShelf.findXBlockByName(name)
        as XBlock<ID, ITEM, ITEM_DETAIL, FORM_PATCH>;
    //
    executionTrace.addExecutionIntent(
      codeId: "#077340",
      owner: this,
      executionIntentType: BlockCurrentItemModelPrepareFormToCreateItemIntent,
      suffixShortDesc: "",
    );
    final executionIntent = thisXBlock.xBlockCurrentItemModel
        ._createAndSetBlockCurrentItemModelExecutionIntentPrepareFormToCreateItem(
      xBlock: thisXBlock,
      initDirty: initDirty,
      formPatch: formPatch,
    );
    FlutterArtist._rootQueue._addXRootQueueItem(xRootQueueItem: xShelf);
    await FlutterArtist.executor._executeExecutionUnitQueue();
    //
    return executionIntent.result;
  }

  // ***************************************************************************
  // ***************************************************************************

  @_RootMethodAnnotation()
  @_ReturnExecutionUnitResultMethodAnnotation()
  @_BlockDeleteSelectedItemsAnnotation()
  Future<BlockItemsDeletionResult<ID, ITEM, ITEM_DETAIL>> deleteSelectedItems({
    required CurrentItemInclusion currentItemInclusion,
    required bool stopIfError,
  }) async {
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "deleteSelectedItems",
      parameters: {
        "currentItemInclusion": currentItemInclusion,
        "stopIfError": stopIfError,
      },
      isLibMethod: true,
    );
    List<ITEM> selItems = _blockData.getSelectedItems(
      currentItemInclusion: currentItemInclusion,
    );
    executionTrace.addInfo(
      codeId: "#066000",
      shortDesc: "Selected Items: ${debugObjHtml(selItems)}..",
    );
    //
    return await __deleteItems(
      executionTrace: executionTrace,
      methodName: "deleteSelectedItems",
      items: selItems,
      stopIfError: stopIfError,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  @_RootMethodAnnotation()
  @_ReturnExecutionUnitResultMethodAnnotation()
  @_BlockDeleteCheckedItemsAnnotation()
  Future<BlockItemsDeletionResult<ID, ITEM, ITEM_DETAIL>> deleteCheckedItems({
    required CurrentItemInclusion currentItemInclusion,
    required bool stopIfError,
  }) async {
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "deleteCheckedItems",
      parameters: {
        "currentItemInclusion": currentItemInclusion,
        "stopIfError": stopIfError,
      },
      isLibMethod: true,
    );
    List<ITEM> chkItems = _blockData.getCheckedItems(
      currentItemInclusion: currentItemInclusion,
    );
    executionTrace.addInfo(
      codeId: "#064000",
      shortDesc: "Checked Items: ${debugObjHtml(chkItems)}..",
    );
    //
    return await __deleteItems(
      executionTrace: executionTrace,
      methodName: "deleteCheckedItems",
      items: chkItems,
      stopIfError: stopIfError,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  @_RootMethodAnnotation()
  @_ReturnExecutionUnitResultMethodAnnotation()
  Future<BlockItemsDeletionResult<ID, ITEM, ITEM_DETAIL>> deleteItems({
    required List<ITEM> items,
    required bool stopIfError,
  }) async {
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "deleteItems",
      parameters: {
        "items": items,
        "stopIfError": stopIfError,
      },
      isLibMethod: true,
    );
    executionTrace.addInfo(
      codeId: "#067000",
      shortDesc: "Items: ${debugObjHtml(items)}..",
    );
    return await __deleteItems(
      executionTrace: executionTrace,
      methodName: "deleteItems",
      items: items,
      stopIfError: stopIfError,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  @_RootMethodAnnotation()
  @_ReturnExecutionUnitResultMethodAnnotation()
  @_BlockDeleteCurrentItemAnnotation()
  Future<BlockItemDeletionResult<ID, ITEM, ITEM_DETAIL>>
      deleteCurrentItem() async {
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "deleteCurrentItem",
      parameters: null,
      isLibMethod: true,
    );
    ITEM? currItem = currentItem;
    //
    return await __deleteItem(
      executionTrace: executionTrace,
      methodName: "deleteCurrentItem",
      item: currItem,
      errCodeIfItemIsNull: ErrCodeIfItemIsNull.noTarget,
      errorIfItemNotInTheBlock: true,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  @_RootMethodAnnotation()
  @_BlockDeleteItemAnnotation()
  @_ReturnExecutionUnitResultMethodAnnotation()
  Future<BlockItemDeletionResult<ID, ITEM, ITEM_DETAIL>> deleteItem({
    required ITEM item,
    bool errorIfItemNotInTheBlock = true,
  }) async {
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "deleteItem",
      parameters: {
        "item": item,
        "errorIfItemNotInTheBlock": errorIfItemNotInTheBlock,
      },
      isLibMethod: true,
    );
    return await __deleteItem(
      executionTrace: executionTrace,
      methodName: "deleteItem",
      item: item,
      errCodeIfItemIsNull: ErrCodeIfItemIsNull.invalidTarget,
      errorIfItemNotInTheBlock: errorIfItemNotInTheBlock,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  // ***************************************************************************
  // ***************************************************************************

  void _processNavigationIntent(
    BuildContext context, {
    required ExecutionUnitResult result,
    required NavigationIntent intent,
  }) {
    try {
      final executionTrace = FlutterArtist.codeFlowLogger._addNavigationIntent(
        ownerClassInstance: this,
        intent: intent,
      );
      final bool isActionSuccess = result.successForFirst;

      executionTrace.addInfo(
        codeId: "#081000",
        shortDesc: "Calling ${debugObjHtml(this)}._processNavigationIntent().",
        parameters: {
          "intent": intent,
        },
      );
      final List<RouteKey> stack = context.faRouter.stack;

      executionTrace.addInfo(
        codeId: "#081020",
        shortDesc: "Route Stack:",
        note: "Open Extra-Info Dialog for details",
        extraInfos: stack.map((rk) => rk.toString()).toList(),
      );

      if (!isActionSuccess && !intent.executeOnFailure) {
        return;
      }
      final router = context.faRouter;
      // to()
      if (intent is _NavigationToIntent) {
        executionTrace.addInfo(
          codeId: "#081040",
          shortDesc: "Calling router.to().",
          parameters: {
            "intent": intent,
          },
        );
        router.to(intent.path, builder: intent.builder, extra: intent.extra);
      }
      // off()
      else if (intent is _NavigationOffIntent) {
        executionTrace.addInfo(
          codeId: "#081080",
          shortDesc: "Calling router.off().",
          parameters: {
            "intent": intent,
          },
        );
        router.off(intent.path, builder: intent.builder, extra: intent.extra);
      }
      // offAll()
      else if (intent is _NavigationOffAllIntent) {
        executionTrace.addInfo(
          codeId: "#081120",
          shortDesc: "Calling router.offAll().",
          parameters: {
            "intent": intent,
          },
        );
        router.offAll(intent.path,
            builder: intent.builder, extra: intent.extra);
      }
      // pop()
      else if (intent is _NavigationPopIntent) {
        executionTrace.addInfo(
          codeId: "#081160",
          shortDesc: "Calling router.pop().",
          parameters: {
            "intent": intent,
          },
        );
        router.pop();
      }
      // dialog()
      else if (intent is _NavigationShowDialogIntent) {
        executionTrace.addInfo(
          codeId: "#081200",
          shortDesc: "Calling router.showDialog().",
          parameters: {
            "intent": intent,
          },
        );
        router.showDialog(
          intent.path,
          builder: intent.builder,
          guards: intent.guards,
          extra: intent.extra,
          barrierDismissible: intent.barrierDismissible,
        );
      }
      // closeAllDialogs()
      else if (intent is _NavigationCloseAllDialogsIntent) {
        executionTrace.addInfo(
          codeId: "#081240",
          shortDesc: "Calling router.closeAllDialogs().",
          parameters: {
            "intent": intent,
          },
        );
        router.closeAllDialogs();
      }
      // endDrawer()
      else if (intent is _NavigationOpenEndDrawerIntent) {
        executionTrace.addInfo(
          codeId: "#081280",
          shortDesc: "Calling Scaffold.of(context).openEndDrawer().",
          parameters: {
            "intent": intent,
          },
        );
        Scaffold.of(context).openEndDrawer();
      }
      // drawer()
      else if (intent is _NavigationOpenDrawerIntent) {
        executionTrace.addInfo(
          codeId: "#081320",
          shortDesc: "Calling Scaffold.of(context).openDrawer().",
          parameters: {
            "intent": intent,
          },
        );
        Scaffold.of(context).openDrawer();
      }
      // Custom Intent.
      else if (intent is _NavigationCustomIntent) {
        executionTrace.addInfo(
          codeId: "#081360",
          shortDesc: "Calling intent.onExecute().",
          parameters: {
            "intent": intent,
          },
        );
        intent.onExecute(context, result);
      }
      // else.
      else {
        throw UnimplementedError("TODO _processNavigationIntent");
      }
    } catch (e, stackTrace) {
      final errorInfo = _handleError(
        module: shelf,
        methodName: "${getClassName(this)}._processNavigationIntent",
        error: e,
        stackTrace: stackTrace,
        showSnackBar: true,
        tipDocument: null,
      );
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  void __broadcastEventFromBlockToOtherShelves({
    required ExecutionTrace executionTrace,
    required EventType eventType,
    required List<ID> effectedItemIds,
  }) {
    if (!effectiveConfig.eventBroadcastEnabled) {
      return;
    }
    //
    _EventDispatcher.broadcastExternal<ID>(
      eventType: eventType,
      eventBlock: this,
      mainEvents: getDeclaredMainBroadcastDataTypes().toList(),
      effectedItemIds: effectedItemIds,
      extraEvents: effectiveConfig.extraBroadcastEvents,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  @_ReturnExecutionUnitResultMethodAnnotation()
  Future<BlockQueryResult<ID, ITEM, ITEM_DETAIL>> __queryBlock({
    required ExecutionTrace executionTrace,
    required BlockQryMethodName qryMethod,
    required ListUpdateStrategy suggestedListUpdateStrategy,
    required BlockAfterQueryDirective afterQueryDirective,
    required FILTER_PATCH? filterPatch,
    required SuggestedSelection? suggestedSelection,
    required Pageable? specifiedPageable,
  }) async {
    final BlockQueryPrecheckResult result = __checkBeforeQuery(
      checkBusy: true,
      checkAllow: true,
      qryMethod: qryMethod,
      specifiedPageable: specifiedPageable,
    );
    if (!result.actionable.yes) {
      return BlockQueryResult._precheckFail(
        precheck: result.actionable.errCode!,
      );
    }
    final Pageable? applyPageable = result.applyPageable;
    final bool isQueryMoreFlow = result.isQueryMoreFlow;
    //
    final XShelf xShelf = _XShelfBlockQuery(
      block: this,
      filterPatch: filterPatch,
      pageable: applyPageable,
      listUpdateStrategy: suggestedListUpdateStrategy,
      afterQueryDirective: afterQueryDirective,
      suggestedSelection: suggestedSelection,
    );
    final xBlock = xShelf.findXBlockByName(name)
        as XBlock<ID, ITEM, ITEM_DETAIL, FORM_PATCH>;

    final BlockQueryIntent<ID, ITEM, ITEM_DETAIL> executionIntent =
        xBlock._createAndSetBlockExecutionIntentQuery(
      isQueryMoreFlow: isQueryMoreFlow,
    );
    //
    FlutterArtist._rootQueue._addXRootQueueItem(xRootQueueItem: xShelf);
    await FlutterArtist.executor._executeExecutionUnitQueue();
    return executionIntent.result;
  }

  // ***************************************************************************
  // ***************************************************************************

  Future<BlockQueryEmptyResult<ID, ITEM, ITEM_DETAIL>> __queryEmpty({
    required ExecutionTrace executionTrace,
    required FILTER_PATCH? filterPatch,
  }) async {
    executionTrace.addInfo(
      codeId: "#053000",
      shortDesc: "Creating <b>$_XShelfBlockQueryEmpty</b>..",
    );

    final XShelf xShelf = _XShelfBlockQueryEmpty(
      block: this,
      filterPatch: filterPatch,
      pageable: pageable,
      listUpdateStrategy: ListUpdateStrategy.replace,
      afterQueryDirective: BlockAfterQueryDirective.setAnItemAsCurrent,
      suggestedSelection: null,
    );

    final thisXBlock = xShelf.findXBlockByName(name)
        as XBlock<ID, ITEM, ITEM_DETAIL, FORM_PATCH>;
    final BlockQueryIntent<ID, ITEM, ITEM_DETAIL> executionIntent =
        thisXBlock._createAndSetBlockExecutionIntentQuery(
      isQueryMoreFlow: false,
    );

    FlutterArtist._rootQueue._addXRootQueueItem(xRootQueueItem: xShelf);
    await FlutterArtist.executor._executeExecutionUnitQueue();

    // as BlockQueryResult<ID, ITEM, ITEM_DETAIL>
    final queryResult = await executionIntent.result;

    return BlockQueryEmptyResult<ID, ITEM, ITEM_DETAIL>._(
      errorInfo: queryResult.errorInfo,
      isFilterError: queryResult
          ._isFilterError, // || thisXBlock.queryResult._isFilterError,
    );
  }

  // ***************************************************************************
  // *********** isAllowXXX() method *******************************************
  // ***************************************************************************

  ///
  /// Allows reset the Form or not according to the application logic.
  ///
  bool isFormResetAllowed() {
    return true;
  }

  // ***************************************************************************
  // ***************************************************************************

  ///
  /// Allows querying the block or not according to the application logic.
  ///
  @override
  bool isQueryAllowed() {
    return true;
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Returns whether preparing the form to create a new item is allowed
  /// according to application business rules.
  // OLD: `isItemCreationAllowed
  bool isCreateItemOnFormAllowed() {
    return true;
  }

  /// Returns whether editing [item] on the form is allowed according to
  /// application business rules.
  // OLD: `isItemUpdateAllowed
  bool isEditItemOnFormAllowed({required ITEM item}) {
    return true;
  }

  /// Returns whether editing the [currentItem] on the form is allowed.
  /// Returns `false` if there is no [currentItem].
  // OLD: `isCurrentItemUpdateAllowed
  bool isEditCurrentItemOnFormAllowed() {
    final ITEM? currItem = currentItem;
    if (currItem == null) {
      return false;
    }
    return isEditItemOnFormAllowed(item: currItem);
  }

  // ***************************************************************************
  // ***************************************************************************

  ///
  /// Allows deleting an Item or not according to the application logic.
  ///
  bool isItemDeletionAllowed({required ITEM item}) {
    return true;
  }

  // ***************************************************************************
  // ***************************************************************************

  bool isCurrentItemDeletionAllowed() {
    ITEM? currentItem = this.currentItem;
    if (currentItem == null) {
      return false;
    }
    return isItemDeletionAllowed(item: currentItem);
  }

  // ***************************************************************************
  // *********** __checkAllowXXX() method **************************************
  // ***************************************************************************

  ///
  /// Allows to Query the Block.
  ///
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

  ///
  /// Allows deleting an Item or not according to the application logic.
  ///
  @_IsAllowPrivateMethodAnnotation()
  CheckAllowResult __checkItemDeletionAllowed({required ITEM item}) {
    try {
      bool allow = isItemDeletionAllowed(item: item);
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
  // *********** __checkXXX() method *******************************************
  // ***************************************************************************

  @_PrecheckPrivateMethod()
  Actionable<BlockItemDeletionPrecheck> __checkBeforeDeleteCurrentItem({
    required bool checkBusy,
    required bool checkAllow,
  }) {
    return __checkBeforeDeleteItem(
      checkBusy: checkBusy,
      item: currentItem,
      errCodeIfItemIsNull: ErrCodeIfItemIsNull.noTarget,
      checkAllow: checkAllow,
      errorIfItemNotInTheBlock: true,
    );
  }

  // ***************************************************************************
  // *********** _checkAllowXXX() method ***************************************
  // ***************************************************************************

  /// Evaluates [isCreateItemOnFormAllowed] safely and wraps any thrown error.
  @_IsAllowPrivateMethodAnnotation()
  CheckAllowResult _checkCreateItemOnFormAllowed() {
    try {
      final bool allow = isCreateItemOnFormAllowed();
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

  /// Evaluates [isEditItemOnFormAllowed] for [item] safely and wraps any thrown error.
  @_IsAllowPrivateMethodAnnotation()
  CheckAllowResult _checkEditItemOnFormAllowed({
    required ITEM item,
  }) {
    try {
      final bool allow = isEditItemOnFormAllowed(item: item);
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

  /// Checks whether the active [currentItem] can be cleared.
  @_PrecheckMethod()
  Actionable<BlockClearCurrentItemPrecheck> checkBeforeClearCurrentItem() {
    return blockCurrentItemModel._checkBeforeClearCurrentItem(
      checkBusy: true,
    );
  }

  @_PrecheckMethod()
  Actionable<BlockBackendActionPrecheck> checkBeforeExecuteBackendAction({
    required BlockBackendAction<ID> action,
    bool checkAllow = true,
  }) {
    return __checkBeforeExecuteBackendAction(
      action: action,
      checkBusy: true,
      checkAllow: checkAllow,
    );
  }

  @_PrecheckPrivateMethod()
  Actionable<BlockBackendActionPrecheck> __checkBeforeExecuteBackendAction({
    required BlockBackendAction<ID> action,
    required bool checkBusy,
    required bool checkAllow,
  }) {
    return BlockBackendActionPrecheckUtils.checkBeforeExecuteBackendAction(
      checkBusy: checkBusy,
      isBusy: FlutterArtist.executor.isBusy,
      blockDataState: dataState,
      checkAllow: checkAllow,
      checkBackendActionAllowed: () =>
          __checkBackendActionAllowed(action: action),
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  @_PrecheckMethod()
  Actionable<BlockClearItemsPrecheck> checkBeforeClearItems() {
    return __checkBeforeClearItems(checkBusy: true);
  }

  @_PrecheckPrivateMethod()
  Actionable<BlockClearItemsPrecheck> __checkBeforeClearItems({
    required bool checkBusy,
  }) {
    final bool hasActiveViews = ui.hasBlockContext(includeDescendants: true);

    return BlockClearItemsPrecheckUtils.checkBeforeClearItems(
      checkBusy: checkBusy,
      isBusy: FlutterArtist.executor.isBusy,
      hasActiveViews: hasActiveViews,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Evaluates [action.isAllowed] safely and wraps any thrown error.
  @_IsAllowPrivateMethodAnnotation()
  CheckAllowResult __checkQuickItemCreationAllowed({
    required BlockQuickItemCreationAction<ID, ITEM, ITEM_DETAIL> action,
  }) {
    try {
      final bool allow = action.isAllowed(
        parentBlockItem: parent?.currentItem,
      );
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

  /// Evaluates [action.isAllowed] safely and wraps any thrown error.
  @_IsAllowPrivateMethodAnnotation()
  CheckAllowResult __checkQuickItemUpdateAllowed({
    required BlockQuickItemUpdateAction<ID, ITEM, ITEM_DETAIL> action,
  }) {
    try {
      final bool allow = action.isAllowed(
        parentBlockItem: parent?.currentItem,
      );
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

  /// Evaluates [action.isAllowed] safely and wraps any thrown error.
  @_IsAllowPrivateMethodAnnotation()
  CheckAllowResult __checkBackendActionAllowed({
    required BlockBackendAction<ID> action,
  }) {
    try {
      final bool allow = action.isAllowed(
        parentBlockItem: parent?.currentItem,
      );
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

  @override
  bool isStateReadyForForm() {
    if (dataState.isNone || dataState.isPending || dataState.isLoadedStale) {
      return false;
    } else if (dataState.isLoadedFresh) {
      return true;
    } else {
      // Never run.
      throw UnimplementedError("Block: Never run");
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  @_PrecheckMethod()
  Actionable<BlockItemDeletionPrecheck> checkBeforeDeleteCurrentItem({
    bool checkAllow = true,
  }) {
    return __checkBeforeDeleteCurrentItem(
      checkBusy: true,
      checkAllow: checkAllow,
    );
  }

  @_PrecheckMethod()
  Actionable<BlockItemCreationPrecheck> checkBeforeCreateItemOnForm({
    bool checkAllow = true,
  }) {
    return blockCurrentItemModel._checkBeforeCreateItemOnForm(
      checkBusy: true,
      checkAllow: checkAllow,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Evaluates whether [queryEmpty] is permitted on this block.
  @_PrecheckMethod()
  Actionable<BlockQueryEmptyPrecheck> checkBeforeQueryEmpty() {
    return __checkBeforeQueryEmpty(checkBusy: true);
  }

  @_PrecheckPrivateMethod()
  Actionable<BlockQueryEmptyPrecheck> __checkBeforeQueryEmpty({
    required bool checkBusy,
  }) {
    // Remove condition: __lockAddMoreQuery
    final bool isBusy = FlutterArtist.executor.isBusy;

    return BlockQueryEmptyPrecheckUtils.checkBeforeQueryEmpty(
      checkBusy: checkBusy,
      isBusy: isBusy,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  @_PrecheckMethod()
  Actionable<BlockQueryPrecheck> checkBeforeQuery({
    bool checkAllow = true,
    BlockQryMethodName qryMethod = BlockQryMethodName.query,
    Pageable? specifiedPageable,
  }) {
    BlockQueryPrecheckResult result = __checkBeforeQuery(
      checkBusy: true,
      checkAllow: checkAllow,
      qryMethod: qryMethod,
      specifiedPageable: specifiedPageable,
    );
    return result.actionable;
  }

  // ***************************************************************************

  @_PrecheckPrivateMethod()
  BlockQueryPrecheckResult __checkBeforeQuery({
    required bool checkBusy,
    required bool checkAllow,
    required BlockQryMethodName qryMethod,
    required Pageable? specifiedPageable,
  }) {
    return BlockQueryPrecheckUtils.checkBeforeQuery(
      checkBusy: checkBusy,
      isBusy: FlutterArtist.executor.isBusy,
      qryMethod: qryMethod,
      nativeQueryMode: nativeQueryMode,
      lastQueryType: _lastQueryType,
      defaultPageable: effectiveConfig.defaultPageable,
      currentPagination: paginationInfo,
      specifiedPageable: specifiedPageable,
      checkAllow: checkAllow,
      checkQueryAllowed: () => __checkQueryAllowed(),
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  @_PrecheckMethod()
  Actionable<BlockItemsDeletionPrecheck> checkBeforeDeleteItems({
    required bool checkAllow,
    required List<ITEM> items,
    required bool errorIfItemNotInTheBlock,
  }) {
    return __checkBeforeDeleteItems(
      checkBusy: true,
      checkAllow: checkAllow,
      items: items,
      errorIfItemNotInTheBlock: errorIfItemNotInTheBlock,
    );
  }

  // ***************************************************************************

  @_PrecheckPrivateMethod()
  Actionable<BlockItemsDeletionPrecheck> __checkBeforeDeleteItems({
    required bool checkBusy,
    required bool checkAllow,
    required List<ITEM> items,
    required bool errorIfItemNotInTheBlock,
  }) {
    List<ITEM> deleteItems = FaItemsUtils.removeDuplicatedItems(
      items: items,
      getItemId: _getItemIdInternal,
    );
    //
    // As noted, assuming items are already deduped or handled upstream
    return BlockItemsDeletionPrecheckUtils.checkBeforeDeleteItems<ITEM>(
      checkBusy: checkBusy,
      isBusy: FlutterArtist.executor.isBusy,
      checkAllow: checkAllow,
      items: deleteItems,
      errorIfItemNotInTheBlock: errorIfItemNotInTheBlock,
      findItemSameIdWith: (targetItem) => findItemSameIdWith(item: targetItem),
      checkItemsDeletionAllowed: (validItem) =>
          __checkItemDeletionAllowed(item: validItem),
    );
  }

  // ***************************************************************************

  @_PrecheckMethod()
  Actionable<BlockItemDeletionPrecheck> checkBeforeDeleteItem({
    required ITEM? item,
    ErrCodeIfItemIsNull errCodeIfItemIsNull = ErrCodeIfItemIsNull.invalidTarget,
    bool errorIfItemNotInTheBlock = true,
    bool checkAllow = true,
  }) {
    return __checkBeforeDeleteItem(
      checkBusy: true,
      checkAllow: checkAllow,
      item: item,
      errCodeIfItemIsNull: errCodeIfItemIsNull,
      errorIfItemNotInTheBlock: errorIfItemNotInTheBlock,
    );
  }

  // ***************************************************************************

  @_PrecheckPrivateMethod()
  Actionable<BlockItemDeletionPrecheck> __checkBeforeDeleteItem({
    required bool checkBusy,
    required bool errorIfItemNotInTheBlock,
    required ITEM? item,
    required ErrCodeIfItemIsNull errCodeIfItemIsNull,
    required bool checkAllow,
  }) {
    return BlockItemDeletionPrecheckUtils.checkBeforeDeleteItem(
      checkBusy: checkBusy,
      isBusy: FlutterArtist.executor.isBusy,
      errorIfItemNotInTheBlock: errorIfItemNotInTheBlock,
      item: item,
      errCodeIfItemIsNull: errCodeIfItemIsNull,
      checkAllow: checkAllow,
      findItemSameIdWith: (targetItem) => findItemSameIdWith(item: targetItem),
      checkItemDeletionAllowed: (validItem) =>
          __checkItemDeletionAllowed(item: validItem),
    );
  }

  // ***************************************************************************

  @_PrecheckMethod()
  Actionable<BlockQuickItemCreationPrecheck> checkBeforeQuickCreateItem({
    required BlockQuickItemCreationAction<ID, ITEM, ITEM_DETAIL> action,
    bool checkAllow = true,
  }) {
    return __checkBeforeQuickCreateItem(
      action: action,
      checkBusy: true,
      checkAllow: checkAllow,
    );
  }

  @_PrecheckPrivateMethod()
  Actionable<BlockQuickItemCreationPrecheck> __checkBeforeQuickCreateItem({
    required BlockQuickItemCreationAction<ID, ITEM, ITEM_DETAIL> action,
    required bool checkBusy,
    required bool checkAllow,
  }) {
    return BlockQuickItemCreationPrecheckUtils.checkBeforeQuickCreateItem(
      checkBusy: checkBusy,
      isBusy: FlutterArtist.executor.isBusy,
      blockDataState: dataState,
      checkAllow: checkAllow,
      checkQuickCreateAllowed: () =>
          __checkQuickItemCreationAllowed(action: action),
    );
  }

  @_PrecheckMethod()
  Actionable<BlockQuickItemUpdatePrecheck> checkBeforeQuickUpdateItem({
    required BlockQuickItemUpdateAction<ID, ITEM, ITEM_DETAIL> action,
    bool checkAllow = true,
  }) {
    return __checkBeforeQuickUpdateItem(
      action: action,
      checkBusy: true,
      checkAllow: checkAllow,
    );
  }

  @_PrecheckPrivateMethod()
  Actionable<BlockQuickItemUpdatePrecheck> __checkBeforeQuickUpdateItem({
    required BlockQuickItemUpdateAction<ID, ITEM, ITEM_DETAIL> action,
    required bool checkBusy,
    required bool checkAllow,
  }) {
    return BlockQuickItemUpdatePrecheckUtils.checkBeforeQuickUpdateItem<ITEM>(
      checkBusy: checkBusy,
      isBusy: FlutterArtist.executor.isBusy,
      blockDataState: dataState,
      item: action.item,
      errorIfItemNotInTheBlock: action.config.errorIfItemNotInTheBlock,
      containsItem: (targetItem) => containsItem(targetItem),
      checkAllow: checkAllow,
      checkQuickUpdateAllowed: () =>
          __checkQuickItemUpdateAllowed(action: action),
    );
  }

  // ***************************************************************************

  @_PrecheckMethod()
  Actionable<BlockFormResetPrecheck> checkBeforeResetForm({
    bool checkAllow = true,
  }) {
    return blockCurrentItemModel._checkBeforeResetForm(
      checkBusy: true,
      checkAllow: checkAllow,
    );
  }

  // ***************************************************************************

  @_PrecheckMethod()
  Actionable<BlockFormSavePrecheck> checkBeforeSaveForm({
    bool checkValidate = true,
  }) {
    return blockCurrentItemModel._checkBeforeSaveForm(
      checkBusy: true,
      checkValidate: checkValidate,
    );
  }

  // ***************************************************************************

  @_PrecheckMethod()
  Actionable<BlockItemEditPrecheck> checkBeforeEditItemOnForm({
    required ITEM item,
    bool checkAllow = true,
  }) {
    return blockCurrentItemModel._checkBeforeEditItemOnForm(
      checkBusy: true,
      item: item,
      checkAllow: checkAllow,
    );
  }

  // ***************************************************************************

  @_PrecheckMethod()
  Actionable<BlockItemEditPrecheck> checkBeforeEditCurrentItemOnForm({
    bool checkAllow = true,
  }) {
    return blockCurrentItemModel._checkBeforeEditCurrentItemOnForm(
      checkBusy: true,
      checkAllow: checkAllow,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Checks whether the active [currentItem] can be refreshed.
  @_PrecheckMethod()
  Actionable<BlockRefreshCurrentItemPrecheck> checkBeforeRefreshCurrentItem() {
    return blockCurrentItemModel._checkBeforeRefreshCurrentItem(
      checkBusy: true,
    );
  }

  // ***************************************************************************

  /// Checks whether [item] can be set as the active current item.
  @_PrecheckMethod()
  Actionable<BlockSetCurrentItemPrecheck> checkBeforeSetItemAsCurrent({
    required ITEM item,
  }) {
    return blockCurrentItemModel._checkBeforeSetItemAsCurrent(
      checkBusy: true,
      item: item,
      errCodeIfItemIsNull: ErrCodeIfItemIsNull.invalidTarget,
    );
  }

  // ***************************************************************************

  /// Checks whether the first item in the list can be refreshed and set as current.
  @_PrecheckMethod()
  Actionable<BlockSetCurrentItemPrecheck>
      checkBeforeRefreshFirstItemAndSetAsCurrent() {
    return blockCurrentItemModel._checkBeforeSetItemAsCurrent(
      checkBusy: true,
      item: firstItem,
      errCodeIfItemIsNull: ErrCodeIfItemIsNull.noTarget,
    );
  }

  // ***************************************************************************

  /// Checks whether the last item in the list can be refreshed and set as current.
  @_PrecheckMethod()
  Actionable<BlockSetCurrentItemPrecheck>
      checkBeforeRefreshLastItemAndSetAsCurrent() {
    return blockCurrentItemModel._checkBeforeSetItemAsCurrent(
      checkBusy: true,
      item: lastItem,
      errCodeIfItemIsNull: ErrCodeIfItemIsNull.noTarget,
    );
  }

  // ***************************************************************************

  /// Checks whether the next sibling item can be refreshed and set as current.
  @_PrecheckMethod()
  Actionable<BlockSetCurrentItemPrecheck>
      checkBeforeRefreshNextItemAndSetAsCurrent() {
    return blockCurrentItemModel._checkBeforeSetItemAsCurrent(
      checkBusy: true,
      item: nextSiblingItem,
      errCodeIfItemIsNull: ErrCodeIfItemIsNull.noTarget,
    );
  }

  // ***************************************************************************

  /// Checks whether the previous sibling item can be refreshed and set as current.
  @_PrecheckMethod()
  Actionable<BlockSetCurrentItemPrecheck>
      checkBeforeRefreshPreviousItemAndSetAsCurrent() {
    return blockCurrentItemModel._checkBeforeSetItemAsCurrent(
      checkBusy: true,
      item: previousSiblingItem,
      errCodeIfItemIsNull: ErrCodeIfItemIsNull.noTarget,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  @_PrecheckMethod()
  Actionable<BlockFormEnablePrecheck> checkFormEnable({
    bool checkAllow = true,
  }) {
    return __checkFormEnable(
      checkAllow: checkAllow,
    );
  }

  // ***************************************************************************

  @_PrecheckPrivateMethod()
  Actionable<BlockFormEnablePrecheck> __checkFormEnable({
    bool checkAllow = true,
  }) {
    return BlockFormEnablePrecheckUtils.checkFormEnable<ITEM>(
      checkBusy: true,
      isBusy: FlutterArtist.executor.isBusy,
      hasForm: formModel != null,
      isStateReadyForForm: isStateReadyForForm(),
      formDataState: formModel?.dataState,
      currentItem: currentItem,
      checkAllow: checkAllow,
      checkEditItemOnFormAllowed: (validItem) =>
          _checkEditItemOnFormAllowed(item: validItem),
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  bool hasCurrentItemAndCanEditOnForm() {
    Actionable<BlockItemEditPrecheck> actionable =
        blockCurrentItemModel._checkBeforeEditCurrentItemOnForm(
      checkBusy: true,
      checkAllow: true,
    );
    return actionable.yes;
  }

  // ***************************************************************************
  // ***************************************************************************

  bool hasCurrentItemAndCanDelete() {
    if (currentItem == null) {
      return false;
    }
    Actionable<BlockItemDeletionPrecheck> actionable =
        __checkBeforeDeleteCurrentItem(
      checkBusy: true,
      checkAllow: true,
    );
    return actionable.yes;
  }

  // ***************************************************************************
  // ***************************************************************************

  bool canShowFilterCriteria() {
    ILoggedInUser? loggedInUser = FlutterArtist.loggedInUser;
    return filterModel != null &&
        loggedInUser != null &&
        loggedInUser.isSystemUser;
  }

  // ***************************************************************************
  // ************* ITEM SELECTION/CHECK METHOD *********************************
  // ***************************************************************************

  void __refreshAllViewsAfterCheckedOrSelected() {
    ui.refreshAllViews(
      withoutFilters: false,
      force: true,
    );
  }

  @override
  void clientSideSort({required bool refresh}) {
    _blockData._clientSideSortItems();
    if (refresh) {
      shelf.ui.refreshAllViews();
    }
  }

  // ***************************************************************************
  // ***** BLOCK DATA **********************************************************
  // ***************************************************************************

  Comparable? get parentBlockCurrentItemId {
    return parent?.currentItemId;
  }

  ID? get currentItemId {
    return blockCurrentItemModel._currentData._id;
  }

  ITEM? get currentItem => blockCurrentItemModel._currentData._item;

  ITEM_DETAIL? get currentItemDetail =>
      blockCurrentItemModel._currentData._itemDetail;

  int get currentItemIndex {
    ITEM? ci = currentItem;
    if (ci == null) {
      return -1;
    }
    return items.indexWhere((it) => identical(it, ci));
  }

  // ***************************************************************************
  // ***************************************************************************

  @override
  bool get isEmpty => _blockData._items.isEmpty;

  @override
  bool get isNotEmpty => _blockData._items.isNotEmpty;

  // ***************************************************************************
  // ***************************************************************************

  ///
  /// return a copied list of checked items.
  ///
  List<ITEM> get checkedItems {
    return List.unmodifiable(_blockData._checkedItems);
  }

  ///
  /// return a copied list of selected items.
  ///
  List<ITEM> get selectedItems {
    return List.unmodifiable(_blockData._selectedItems);
  }

  List<ID> get selectedItemIds {
    return selectedItems.map((item) => item.id).toList();
  }

  List<ID> get checkedItemIds {
    return checkedItems.map((item) => item.id).toList();
  }

  List<int> get selectedItemIndexes {
    final allItems = items;
    final List<ITEM> sItems = selectedItems;
    final List<int> indexes = [];
    for (var item in sItems) {
      int idx = allItems.indexWhere((it) => identical(it, item));
      indexes.add(idx);
    }
    return indexes;
  }

  // ***************************************************************************
  // ***************************************************************************

  bool isCurrentItem(ITEM item) {
    final ID? currItemId = currentItemId;
    return _getItemIdInternal(item) == currItemId;
  }

  // ***************************************************************************
  // ***************************************************************************

  bool isCurrentIndex(int index) {
    final ITEM? item = findItemByIndex(index);
    if (item == null) {
      return false;
    }
    return isCurrentItem(item);
  }

  // ***************************************************************************
  // ***************************************************************************

  bool isSelectedIndex(int index) {
    ITEM? item = findItemByIndex(index);
    if (item == null) {
      return false;
    }
    return isSelectedItem(item);
  }

  // ***************************************************************************
  // ***************************************************************************

  bool isSelectedItem(ITEM item) {
    return FaItemsUtils.isListContainItem(
      targetList: _blockData._selectedItems,
      item: item,
      getItemId: _getItemIdInternal,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  bool isCurrentAndSelectedItem(ITEM item) {
    bool c = isCurrentItem(item);
    if (c) {
      return isSelectedItem(item);
    }
    return false;
  }

  // ***************************************************************************
  // ***************************************************************************

  bool isCurrentAndCheckedItem(ITEM item) {
    bool c = isCurrentItem(item);
    if (c) {
      return isCheckedItem(item);
    }
    return false;
  }

  // ***************************************************************************
  // ***************************************************************************

  bool get isCurrentItemSelected {
    ITEM? c = currentItem;
    if (c == null) {
      return false;
    }
    return isSelectedItem(c);
  }

  // ***************************************************************************
  // ***************************************************************************

  bool get isCurrentItemChecked {
    ITEM? c = currentItem;
    if (c == null) {
      return false;
    }
    return isCheckedItem(c);
  }

  // ***************************************************************************
  // ***************************************************************************

  void __setSelectedItem(ITEM item, {required bool selected}) {
    if (selected) {
      FaItemsUtils.insertOrReplaceItemInList(
        item: item,
        targetList: _blockData._selectedItems,
        getItemId: _getItemIdInternal,
      );
    } else {
      FaItemsUtils.removeItemFromList(
        removeItem: item,
        targetList: _blockData._selectedItems,
        getItemId: _getItemIdInternal,
      );
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  void __toggleSelectItem(ITEM item) {
    bool selected = isSelectedItem(item);
    __setSelectedItem(item, selected: !selected);
  }

  // ***************************************************************************
  // ***************************************************************************

  void setSelectedItem(ITEM item, {required bool selected}) {
    __setSelectedItem(item, selected: selected);
    __refreshAllViewsAfterCheckedOrSelected();
  }

  // ***************************************************************************
  // ***************************************************************************

  void toggleSelectItem(ITEM item) {
    __toggleSelectItem(item);
    __refreshAllViewsAfterCheckedOrSelected();
  }

  // ***************************************************************************
  // ***************************************************************************

  void __setSelectedItems({required List<ITEM> items}) {
    FaItemsUtils.insertOrReplaceItemsInList(
      items: items,
      targetList: _blockData._selectedItems,
      getItemId: _getItemIdInternal,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  @override
  ITEM? findItemByIndex(int index) {
    if (index < 0 || index >= _blockData._items.length) {
      return null;
    }
    return _blockData._items[index];
  }

  // ***************************************************************************
  // ***************************************************************************

  @override
  bool isSame({
    required ITEM? item1,
    required ITEM? item2,
  }) {
    if (item1 == null && item2 == null) {
      return true;
    }
    if (item1 != null && item2 != null) {
      final ID? id1 = _getItemIdInternal(item1);
      final ID? id2 = _getItemIdInternal(item2);
      return id1 == id2;
    }
    return false;
  }

  // ***************************************************************************
  // ***************************************************************************

  @override
  ITEM? get firstItem {
    return _blockData._items.firstOrNull;
  }

  // ***************************************************************************
  // ***************************************************************************

  @override
  ITEM? get lastItem {
    return _blockData._items.lastOrNull;
  }

  // ***************************************************************************
  // ***************************************************************************

  ///
  /// Check if the first item is current item.
  ///
  bool get isCurrentItemAtStart {
    ITEM? first = firstItem;
    ITEM? current = currentItem;
    if (first == null || current == null) {
      return false;
    }
    return _getItemIdInternal(first) == _getItemIdInternal(current);
  }

  // ***************************************************************************
  // ***************************************************************************

  ///
  /// Check if the last item is current item.
  ///
  bool get isCurrentItemAtEnd {
    ITEM? last = lastItem;
    ITEM? current = currentItem;
    if (last == null || current == null) {
      return false;
    }
    return _getItemIdInternal(last) == _getItemIdInternal(current);
  }

  // ***************************************************************************
  // ***************************************************************************

  ITEM? findNextSiblingItem({
    required ITEM item,
  }) {
    return FaItemsUtils.findNextSiblingItemInList(
      item: item,
      targetList: _blockData._items,
      getItemId: _getItemIdInternal,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  ITEM? findPreviousSiblingItem({
    required ITEM item,
  }) {
    return FaItemsUtils.findPreviousSiblingItemInList(
      item: item,
      targetList: _blockData._items,
      getItemId: _getItemIdInternal,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  ITEM? findSiblingItem({
    required ITEM item,
  }) {
    return FaItemsUtils.findSiblingItemInList(
      item: item,
      targetList: _blockData._items,
      getItemId: _getItemIdInternal,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  @override
  ITEM? findItemSameIdWith({
    required ITEM item,
  }) {
    ID id = _getItemIdInternal(item);
    return findItemById(id);
  }

  // ***************************************************************************
  // ***************************************************************************

  @override
  ITEM? findItemById(ID itemId) {
    return FaItemsUtils.findItemInListById(
      id: itemId,
      targetList: _blockData._items,
      getItemId: _getItemIdInternal,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  ///
  /// The next item of the current item.
  /// Return null if no current item or the current item is the last item.
  ///
  ITEM? get nextSiblingItem {
    if (currentItem == null) {
      return null;
    }
    return findNextSiblingItem(item: currentItem!);
  }

  // ***************************************************************************
  // ***************************************************************************

  ///
  /// The previous item of the current item.
  /// Return null if no current item or the current item is the first item.
  ///
  ITEM? get previousSiblingItem {
    if (currentItem == null) {
      return null;
    }
    return findPreviousSiblingItem(item: currentItem!);
  }

  // ***************************************************************************
  // ***************************************************************************

  @override
  bool containsItem(ITEM item) {
    return FaItemsUtils.isListContainItem(
      targetList: _blockData._items,
      item: item,
      getItemId: _getItemIdInternal,
    );
  }

  bool isCheckedItem(ITEM item) {
    return FaItemsUtils.isListContainItem(
      targetList: _blockData._checkedItems,
      item: item,
      getItemId: _getItemIdInternal,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  bool isCheckedIndex(int index) {
    ITEM? item = findItemByIndex(index);
    if (item == null) {
      return false;
    }
    return isCheckedItem(item);
  }

  // ***************************************************************************
  // ***************************************************************************

  void __setCheckedItem(ITEM item, {required bool checked}) {
    if (checked) {
      FaItemsUtils.insertOrReplaceItemInList(
        item: item,
        targetList: _blockData._checkedItems,
        getItemId: _getItemIdInternal,
      );
    } else {
      FaItemsUtils.removeItemFromList(
        removeItem: item,
        targetList: _blockData._checkedItems,
        getItemId: _getItemIdInternal,
      );
    }
  }

  void __toggleCheckItem(ITEM item) {
    bool checked = isCheckedItem(item);
    __setCheckedItem(item, checked: !checked);
  }

  void toggleCheckItem(ITEM item) {
    __toggleCheckItem(item);
    __refreshAllViewsAfterCheckedOrSelected();
  }

  void setCheckedItem(ITEM item, {required bool checked}) {
    __setCheckedItem(item, checked: checked);
    __refreshAllViewsAfterCheckedOrSelected();
  }

  // ***************************************************************************
  // ***************************************************************************

  void __setCheckedItems(List<ITEM> items) {
    FaItemsUtils.insertOrReplaceItemsInList(
      items: items,
      targetList: _blockData._checkedItems,
      getItemId: _getItemIdInternal,
    );
  }

  void setCheckedItems(List<ITEM> items) {
    __setCheckedItems(items);
    __refreshAllViewsAfterCheckedOrSelected();
  }

  void checkAllItems() {
    __setCheckedItems(_blockData._items);
    __refreshAllViewsAfterCheckedOrSelected();
  }

  // ***************************************************************************
  // ***************************************************************************

  void setSelectedItems(List<ITEM> items) {
    __setSelectedItems(items: items);
    __refreshAllViewsAfterCheckedOrSelected();
  }

  // ***************************************************************************
  // ***************************************************************************

  void uncheckAllItems() {
    _blockData._checkedItems.clear();
    __refreshAllViewsAfterCheckedOrSelected();
  }

  // ***************************************************************************
  // ***************************************************************************

  void __selectAllItems() {
    __setSelectedItems(items: _blockData._items);
  }

  void selectAllItems() {
    __selectAllItems();
    __refreshAllViewsAfterCheckedOrSelected();
  }

  // ***************************************************************************
  // ***************************************************************************

  void deselectAllItems() {
    _blockData._selectedItems.clear();
    __refreshAllViewsAfterCheckedOrSelected();
  }

  // ***************************************************************************
  // ***************************************************************************

  bool get hasPreviousItem => previousSiblingItem != null;

  // ***************************************************************************
  // ***************************************************************************

  bool get hasNextItem => nextSiblingItem != null;

  // ***************************************************************************
  // ***************************************************************************
  // ***************************************************************************

  bool __checkBeforeChangeTheItemPositionManually() {
    if (effectiveConfig.clientSideSortStrategy != SortStrategy.manual) {
      showErrorSnackBar(
        message: "Can not change the position",
        errorDetails: [
          "You need to set block.config.clientSideSortStrategy to ${SortStrategy.manual}"
        ],
      );
      return false;
    }
    return true;
  }

  // bool swapItemsByIndexes({required int index1, required int index2}) {
  //   if (!__checkBeforeChangeTheItemPositionManually()) {
  //     return false;
  //   }
  //   if (index1 >= 0 &&
  //       index1 < itemCount &&
  //       index2 >= 0 &&
  //       index2 < itemCount) {
  //     ITEM it1 = __blockData._items[index1];
  //     ITEM it2 = __blockData._items[index2];
  //     //
  //     __blockData._items[index1] = it2;
  //     __blockData._items[index2] = it1;
  //     return true;
  //   }
  //   return false;
  // }

  // ***************************************************************************
  // ***************************************************************************

  bool swapPositions({required ITEM item1, required ITEM item2}) {
    if (!__checkBeforeChangeTheItemPositionManually()) {
      return false;
    }
    bool success = FaItemsUtils.swapPositionsByIds(
      itemId1: _getItemIdInternal(item1),
      itemId2: _getItemIdInternal(item2),
      targetList: _blockData._items,
      getItemId: _getItemIdInternal,
    );
    if (success) {
      ui.refreshAllViews(withoutFilters: true);
    }
    return success;
  }

  // ***************************************************************************
  // ***************************************************************************

  bool moveItemToNewIndexPosition({
    required ITEM item,
    required int newIndexPosition,
  }) {
    if (!__checkBeforeChangeTheItemPositionManually()) {
      return false;
    }
    bool success = FaItemsUtils.moveItemToNewIndexPosition(
      item: item,
      newIndexPosition: newIndexPosition,
      targetList: _blockData._items,
      getItemId: _getItemIdInternal,
    );
    if (success) {
      ui.refreshAllViews(withoutFilters: true);
    }
    return success;
  }

  // ***************************************************************************
  // ***************************************************************************

  _ProcessedQueryResult<ID, ITEM, FILTER_CRITERIA> __processQueryResult({
    required FilterCriteriaSnapshot<FILTER_CRITERIA>?
        usedFilterCriteriaSnapshot,
    required Pageable? usedPageable,
    //
    required List<ITEM>? queriedItemList,
    required PaginationInfo? queriedPaginationInfo,
    required BlockDataState newBlockDataState,
    required ActionResultState queryResultState,
  }) {
    final List<ITEM> queriedItems = queriedItemList ?? [];
    //
    final List<ITEM> validItems = [];
    final List<ITEM> invalidItems = [];
    final List<ITEM> errorItems = [];
    ErrorInfo? errorInfo;
    //
    final Object? parentBlkCurrItemId = parentBlockCurrentItemId;
    if (parentBlkCurrItemId == null) {
      validItems.addAll(queriedItems);
    } else {
      if (effectiveConfig.enforceParentLinkConstraint) {
        for (var item in queriedItems) {
          try {
            Object parentBlkItemId = resolveParentBlockItemId(item: item);
            if (parentBlkItemId == parentBlkCurrItemId) {
              validItems.add(item);
            } else {
              invalidItems.add(item);
            }
          } catch (e, stackTrace) {
            errorInfo ??= _handleError(
              module: shelf,
              methodName: "resolveParentBlockItemId",
              error: e,
              stackTrace: stackTrace,
              showSnackBar: true,
              tipDocument: TipDocument.blockResolveParentBlockItemId,
            );
            errorItems.add(item);
          }
        }
      } else {
        validItems.addAll(queriedItems);
      }
    }
    //
    if (errorInfo == null) {
      if (invalidItems.isNotEmpty) {
        _handleWarning(
          shelf: shelf,
          methodName: "resolveParentBlockItemId",
          warningMessage:
              '${queriedItems.length} items were just queried (${getClassNameWithoutGenerics(this)}). '
              '${errorItems.length} items failed during the validation process, '
              'and ${invalidItems.length} items did not match the current item of the parent block.',
          stackTrace: null,
          showSnackBar: true,
          tipDocument: TipDocument.blockResolveParentBlockItemId,
        );
      }
    }
    //
    return _ProcessedQueryResult(
      parentBlockCurrentItemId: parentBlockCurrentItemId,
      usedXFilterCriteria: usedFilterCriteriaSnapshot,
      usedPageable: usedPageable,
      //
      queriedItemList: queriedItemList,
      queriedPaginationInfo: queriedPaginationInfo,
      queryResultState: queryResultState,
      newBlockDataState: newBlockDataState,
      //
      validItems: validItems,
      invalidItems: invalidItems,
      errorItems: errorItems,
      errorInfo: errorInfo,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  void __refreshQueryingState({required bool isQuerying}) {
    try {
      __isQuerying = isQuerying;
      ui.refreshControlBars(force: true);
    } catch (e) {}
  }

  // ***************************************************************************
  // ***************************************************************************

  void __refreshDeletingState({required bool isDeleting}) {
    try {
      __isDeleting = isDeleting;
      ui.refreshControlBars(force: true);
    } catch (e) {}
  }

  // ***************************************************************************
  // ***************************************************************************

  void _refreshSavingState({required bool isSaving}) {
    try {
      __isSaving = isSaving;
      ui.refreshControlBars(force: true);
    } catch (e) {}
  }

  // ***************************************************************************
  // ***************************************************************************

  bool moveItemByIndexPosition({
    required int oldIndexPosition,
    required int newIndexPosition,
  }) {
    if (!__checkBeforeChangeTheItemPositionManually()) {
      return false;
    }
    bool success = FaItemsUtils.moveItemByIndexPosition(
      oldIndexPosition: oldIndexPosition,
      newIndexPosition: newIndexPosition,
      targetList: _blockData._items,
      getItemId: _getItemIdInternal,
    );
    if (success) {
      ui.refreshAllViews(withoutFilters: true);
    }
    return success;
  }

  // ***************************************************************************
  // ***************************************************************************

  BlockItemDeletionResult<ID, ITEM, ITEM_DETAIL>
      _createEmptyItemDeletionResult() {
    return BlockItemDeletionResult<ID, ITEM, ITEM_DETAIL>(candidateItem: null);
  }

  BlockItemsDeletionResult<ID, ITEM, ITEM_DETAIL>
      _createEmptyItemsDeletionResult({
    required List<ITEM> candidateItems,
  }) {
    return BlockItemsDeletionResult<ID, ITEM, ITEM_DETAIL>(
      candidateItems: candidateItems,
    );
  }

  BlockPrepareItemCreationResult<ID, ITEM, ITEM_DETAIL>
      _createEmptyItemCreationResult() {
    return BlockPrepareItemCreationResult<ID, ITEM, ITEM_DETAIL>();
  }

  // ***************************************************************************
  // ***************************************************************************

  @_PrecheckMethod()
  Actionable<ShowFilterModelInspectorPrecheck>
      checkBeforeShowFilterModelInspector() {
    return registeredOrDefaultFilterModel.checkBeforeShowFilterModelInspector();
  }

  @override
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

  @override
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

  String _debugItemTypeHtml() {
    return "<b>${getItemType()}</b>";
  }

  String _debugItemDetailTypeHtml() {
    return "<b>${getItemDetailType()}</b>";
  }

  // ***************************************************************************
  // ***************************************************************************

  Future<void> showDebugSyncSessionState({
    required BuildContext context,
  }) async {
    await showDialog(
      context: context,
      builder: (BuildContext context) {
        final bool provideItemsContext = ui.hasBlockContext(
          includeDescendants: true,
        );
        return DebugBlockSyncSessionStateDialog<ID>(
          snapshot: BlockSyncDiagnosticSnapshot<ID>(
            syncSessionState: _blockSyncSessionState,
            blockDataState: dataState,
            effectiveConfig: effectiveConfig,
            itemIds: itemIds,
            parentBlockCurrentItemId: parentBlockCurrentItemId,
            filterCriteria: filterCriteria,
            queryHint: QueryHint.none,
            provideItemsContext: provideItemsContext,
          ),
        );
      },
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  Future<void> showDebugItemSyncSessionState({
    required BuildContext context,
    String title = "Block Item Sync Session State Inspector",
  }) async {
    await showDialog(
      context: context,
      builder: (BuildContext context) {
        return DebugBlockItemSyncSessionStateDialog<ID>(
          title: title,
          itemSyncSessionState:
              blockCurrentItemModel._blockItemSyncSessionState,
          block: this,
        );
      },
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
    return DebugBlockStateView(
      block: this,
      vertical: vertical,
      showTitle: showTitle,
      debugBlockOptions: const DebugBlockOptions(),
      debugFormOptions: const DebugFormOptions(),
      debugPaginationOptions: const DebugPaginationOptions(),
    );
  }

  // ***************************************************************************
  // ***************************************************************************
  // ***************************************************************************

  void __assertThisXBlock(XBlock thisXBlock) {
    if (thisXBlock.block != this || thisXBlock.name != name) {
      String message = "Error Assert block: ${thisXBlock.block} - $this";
      print("FATAL ERROR: $message");
      throw message;
    }
  }
}
