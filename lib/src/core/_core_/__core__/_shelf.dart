part of '../core.dart';

abstract class Shelf extends FeatureModule {
  Shelf get shelf => this;

  bool get deferReactions {
    Set<Type>? excludeDeferShelfTypes =
        FlutterArtist.backstage._defermentInfo?.excludeShelfTypes;
    if (excludeDeferShelfTypes == null) {
      return false;
    }
    if (excludeDeferShelfTypes.contains(runtimeType)) {
      return false;
    }
    return true;
  }

  late final debug = _ShelfDebugInfo(shelf: this);

  late final ShelfConfig config;
  late final ShelfEffectiveConfig effectiveConfig;

  late final ShelfStructure _shelfStruct;

  String? get description => _shelfStruct.description;

  // All filterModels including the default filterModel.
  final List<FilterModel> _allFilterModels = [];

  List<String> get filterNames =>
      List.unmodifiable(_shelfStruct.filterModels.keys);

  final List<LovModel> _lovModels = [];

  List<LovModel> get lovModels => List.unmodifiable(_lovModels);

  // All formModels.
  final List<BlockFormModel> _allFormModels = [];

  final Map<String, Scalar> __scalarMap = {};

  final List<Scalar> _rootScalars = [];

  List<Scalar> get rootScalars => List.unmodifiable(_rootScalars);

  List<Scalar> get scalars {
    List<Scalar> ret = [];
    for (Scalar rootScalar in _rootScalars) {
      ret.add(rootScalar);
      ret.addAll(rootScalar.descendantScalars);
    }
    return ret;
  }

  final Map<String, Block> __blockMap = {};
  final Map<String, LovModel> __lovModelMap = {};

  final List<Block> _rootBlocks = [];

  List<Block> get rootBlocks => List.unmodifiable(_rootBlocks);

  List<Block> get blocks {
    List<Block> ret = [];
    for (Block rootBlock in _rootBlocks) {
      ret.add(rootBlock);
      ret.addAll(rootBlock.descendantBlocks);
    }
    return ret;
  }

  List<Block> get leafBlocks {
    List<Block> ret = [];
    for (Block block in __blockMap.values) {
      if (block.childBlocks.isEmpty) {
        ret.add(block);
      }
    }
    return ret;
  }

  bool _isStructError = false;

  String? _structError;

  bool get isStructError => _isStructError;

  String? get structError => _structError;

  late final int _shelfLocalId = __shelfSequence++;

  @override
  String get name => FlutterArtist.storage._getShelfName(runtimeType);

  String get shelfId => "${name}_$_shelfLocalId";

  @override
  late final ui = _ShelfUiComponents(shelf: this);

  // ***************************************************************************
  // ***************************************************************************

  bool _hasReactionBookmark() {
    for (Block block in __blockMap.values) {
      bool has = block._hasReactionBookmark();
      if (has) {
        return true;
      }
    }
    for (Scalar scalar in __scalarMap.values) {
      bool has = scalar._hasReactionBookmark();
      if (has) {
        return true;
      }
    }
    return false;
  }

  // ***************************************************************************
  // ***************************************************************************

  Shelf() {
    __onInit();
  }

  // ***************************************************************************
  // ***************************************************************************

  void __onInit() {
    _shelfStruct = defineShelfStructure();
    config = _shelfStruct._config;
    effectiveConfig = ShelfEffectiveConfig._fromConfig(_shelfStruct._config);

    for (String filterModelName in _shelfStruct.filterModels.keys) {
      FilterModel filterModel = _shelfStruct.filterModels[filterModelName]!;
      if (__isFilterModelAlreadyBound(filterModel)) {
        String existingOwnerInfo = __describeBoundFilterModel(filterModel);
        throw AppFatalErrorUtils.___registerError(
            "Duplicate or reused FilterModel instance '${getClassName(filterModel)}' "
            "detected for key '$filterModelName' in '${getClassName(this)}'.\n"
            "This FilterModel instance is already bound ($existingOwnerInfo).\n"
            "Always instantiate a new FilterModel directly inside "
            "${getClassName(this)}.defineShelfStructure() and never share the same instance across entries or Shelves.");
      }
      filterModel.name = filterModelName;
      filterModel.shelf = this;
      //
      _allFilterModels.add(filterModel);
    }
    //
    // Scalar:
    //
    List<Scalar> rootScalars = _shelfStruct.scalars;
    for (Scalar rootScalar in rootScalars) {
      if (__isScalarAlreadyBound(rootScalar)) {
        String existingOwnerInfo = __describeBoundScalar(rootScalar);
        throw AppFatalErrorUtils.___registerError(
            "Duplicate or reused Scalar instance '${getClassName(rootScalar)}' "
            "(name: '${rootScalar.name}') detected in '${getClassName(this)}'.\n"
            "This Scalar instance is already bound ($existingOwnerInfo).\n"
            "Always instantiate a new Scalar directly inside "
            "${getClassName(this)}.defineShelfStructure() and never reuse the same instance.");
      }
      rootScalar._parent = null;
      _rootScalars.add(rootScalar);
      __registerScalarCascade(rootScalar);
    }
    //
    // Block:
    //
    List<Block> rootBlocks = _shelfStruct.blocks;
    for (Block rootBlock in rootBlocks) {
      if (__isBlockAlreadyBound(rootBlock)) {
        String existingOwnerInfo = __describeBoundBlock(rootBlock);
        throw AppFatalErrorUtils.___registerError(
            "Duplicate or reused Block instance '${getClassName(rootBlock)}' "
            "(name: '${rootBlock.name}') detected in '${getClassName(this)}'.\n"
            "This Block instance is already bound ($existingOwnerInfo).\n"
            "Always instantiate a new Block directly inside "
            "${getClassName(this)}.defineShelfStructure() and never reuse the same instance.");
      }
      rootBlock.parent = null;
      _rootBlocks.add(rootBlock);
      __registerBlockCascade(rootBlock);
    }
    //
    // LovModel:
    //
    List<LovModel> lovModels = _shelfStruct.lovModels;
    for (LovModel lovModel in lovModels) {
      _lovModels.add(lovModel);
      __registerLovModel(lovModel);
    }
  }

  // ***************************************************************************
  // INSTANCE REUSE / DOUBLE-BINDING GUARDS
  // ***************************************************************************

  bool __isFilterModelAlreadyBound(FilterModel filterModel) {
    if (_allFilterModels.any((f) => identical(f, filterModel))) {
      return true;
    }
    try {
      filterModel.shelf;
      return true;
    } on Error {
      return false;
    }
  }

  String __describeBoundFilterModel(FilterModel filterModel) {
    try {
      return "shelf: '${filterModel.shelf.name}', filterName: '${filterModel.name}'";
    } on Error {
      return "already registered in current Shelf";
    }
  }

  bool __isScalarAlreadyBound(Scalar scalar) {
    if (__scalarMap.values.any((s) => identical(s, scalar))) {
      return true;
    }
    try {
      scalar.shelf;
      return true;
    } on Error {
      return false;
    }
  }

  String __describeBoundScalar(Scalar scalar) {
    try {
      return "shelf: '${scalar.shelf.name}', scalarName: '${scalar.name}'";
    } on Error {
      return "already registered in current Shelf";
    }
  }

  bool __isBlockAlreadyBound(Block block) {
    if (__blockMap.values.any((b) => identical(b, block))) {
      return true;
    }
    try {
      block.shelf;
      return true;
    } on Error {
      return false;
    }
  }

  String __describeBoundBlock(Block block) {
    try {
      return "shelf: '${block.shelf.name}', blockName: '${block.name}'";
    } on Error {
      return "already registered in current Shelf";
    }
  }

  bool __isFormModelAlreadyBound(
    BlockFormModel formModel,
    Block expectedOwnerBlock,
  ) {
    if (_allFormModels.any((f) => identical(f, formModel))) {
      return true;
    }
    try {
      if (!identical(formModel.block, expectedOwnerBlock)) {
        return true;
      }
      formModel.shelf;
      return true;
    } on Error {
      return false;
    }
  }

  String __describeBoundFormModel(BlockFormModel formModel) {
    try {
      return "shelf: '${formModel.shelf.name}', blockName: '${formModel.block.name}'";
    } on Error {
      return "already bound to another Block";
    }
  }

  bool __isLovModelAlreadyBound(LovModel lovModel) {
    if (__lovModelMap.values.any((l) => identical(l, lovModel))) {
      return true;
    }
    try {
      lovModel.shelf;
      return true;
    } on Error {
      return false;
    }
  }

  String __describeBoundLovModel(LovModel lovModel) {
    try {
      return "shelf: '${lovModel.shelf.name}', lovName: '${lovModel.name}'";
    } on Error {
      return "already registered in current Shelf";
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  void __registerLovModel(LovModel lovModel) {
    if (__isLovModelAlreadyBound(lovModel)) {
      String existingOwnerInfo = __describeBoundLovModel(lovModel);
      throw AppFatalErrorUtils.___registerError(
          "Duplicate or reused LovModel instance '${getClassName(lovModel)}' "
          "(name: '${lovModel.name}') detected in '${getClassName(this)}'.\n"
          "This LovModel instance is already bound ($existingOwnerInfo).\n"
          "Always instantiate a new LovModel directly inside "
          "${getClassName(this)}.defineShelfStructure() and never reuse the same instance.");
    }
    if (__lovModelMap.containsKey(lovModel.name)) {
      throw AppFatalErrorUtils.___registerError(
          "Duplicate lovModel '${lovModel.name}' in '${getClassName(this)}'\n"
          "Double-check ${getClassName(this)}.defineShelfStructure() method");
    } else {
      __lovModelMap[lovModel.name] = lovModel;
    }
    //
    lovModel.shelf = this;
    final FilterModel? filterModel = lovModel._registeredFilterModel;

    if (filterModel != null) {
      // Prevent sharing the same FilterModel instance with ShelfStructure,
      // another LovModel, or an external Shelf.
      if (__isFilterModelAlreadyBound(filterModel)) {
        String existingOwnerInfo = __describeBoundFilterModel(filterModel);
        throw AppFatalErrorUtils.___registerError(
            "The FilterModel '${getClassName(filterModel)}' of LovModel '${lovModel.name}' "
            "in '${getClassName(this)}' is already bound ($existingOwnerInfo).\n"
            "Each LovModel must receive its own dedicated FilterModel instance created directly inside "
            "${getClassName(this)}.defineShelfStructure() and cannot share it with ShelfStructure.filterModels, "
            "another LovModel, or another Shelf.");
      }

      const Type filterPatchType = FilterPatch;
      final filterPatchBase = filterPatchType.toString();
      final filterPatchF = filterModel.getFilterPatchType().toString();
      final filterPatchL = lovModel.getFilterPatchType().toString();

      if (filterPatchF == filterPatchBase) {
        throw AppFatalErrorUtils.___registerError(
            "You need to create your own class that extends the '$filterPatchBase' class \n"
            "or use the 'EmptyFilterPatch' class to use in the '${getClassName(filterModel)}' declaration \n\n"
            " >> Currently, ${getClassName(filterModel)}<FILTER_PATCH> = <$filterPatchF>");
      }

      if (filterPatchF != filterPatchL) {
        throw AppFatalErrorUtils.___registerError(
            "The LovModel and its FilterModel must have the same FILTER_PATCH type.\n\n"
            " >> ${getClassName(lovModel)}<FILTER_PATCH> = <$filterPatchL> \n"
            " >> ${getClassName(filterModel)}<FILTER_PATCH> = <$filterPatchF>");
      }

      const Type filterCriteriaType = FilterCriteria;
      final filterCriteriaBase = filterCriteriaType.toString();
      final filterCriteriaF = filterModel.getFilterCriteriaType().toString();
      final filterCriteriaL = lovModel.getFilterCriteriaType().toString();

      if (filterCriteriaF == filterCriteriaBase) {
        throw AppFatalErrorUtils.___registerError(
            "You need to create your own class that extends from '$filterCriteriaBase' "
            "as FILTER_CRITERIA for '${getClassName(filterModel)}'\n\n"
            " >> Currently, ${getClassName(filterModel)}<FILTER_CRITERIA> = <$filterCriteriaF>");
      }

      if (filterCriteriaF != filterCriteriaL) {
        throw AppFatalErrorUtils.___registerError(
            "The LovModel and its Filter-Model must have the same FILTER_CRITERIA type. \n"
            " >> ${getClassName(lovModel)}<FILTER_CRITERIA> = <$filterCriteriaL> \n"
            " >> ${getClassName(filterModel)}<FILTER_CRITERIA> = <$filterCriteriaF>");
      }

      filterModel.name = "${lovModel.name}-@-lov-filter-model";
      filterModel.shelf = this;
      _allFilterModels.add(filterModel);
      lovModel._registeredOrDefaultFilterModel = filterModel;
    } else {
      const Type emptyFilterPatchType = EmptyFilterPatch;
      final filterPatchEmpty = emptyFilterPatchType.toString();
      final filterPatchL = lovModel.getFilterPatchType().toString();

      if (filterPatchL != filterPatchEmpty) {
        throw AppFatalErrorUtils.___registerError(
            "Filter-Patch of '${getClassName(lovModel)}' LovModel must be '$filterPatchEmpty' "
            "because this LovModel does not have a FILTER_MODEL.\n\n"
            " >> Currently, ${getClassName(lovModel)}<FILTER_PATCH> = <$filterPatchL>");
      }

      const Type emptyFilterCriteriaType = EmptyFilterCriteria;
      final filterCriteriaEmpty = emptyFilterCriteriaType.toString();
      final filterCriteriaL = lovModel.getFilterCriteriaType().toString();

      if (filterCriteriaL != filterCriteriaEmpty) {
        throw AppFatalErrorUtils.___registerError(
            "Filter-Criteria of '${getClassName(lovModel)}' LovModel must be '$filterCriteriaEmpty' "
            "because this LovModel does not have a FILTER_MODEL.\n\n"
            " >> Currently, ${getClassName(lovModel)}<FILTER_CRITERIA> = <$filterCriteriaL>");
      }

      FilterModel defaultFilterModel = _DefaultFilterModel(
        name: "${lovModel.name}-@-default-lov-filter-model",
        shelf: this,
      );
      _allFilterModels.add(defaultFilterModel);
      lovModel._registeredOrDefaultFilterModel = defaultFilterModel;
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  void __registerScalarCascade(Scalar scalar) {
    if (__isScalarAlreadyBound(scalar)) {
      String existingOwnerInfo = __describeBoundScalar(scalar);
      throw AppFatalErrorUtils.___registerError(
          "Duplicate or reused Scalar instance '${getClassName(scalar)}' "
          "(name: '${scalar.name}') detected in '${getClassName(this)}'.\n"
          "This Scalar instance is already bound ($existingOwnerInfo).\n"
          "Always instantiate a new Scalar directly inside "
          "${getClassName(this)}.defineShelfStructure() and never reuse the same instance.");
    }
    if (__scalarMap.containsKey(scalar.name)) {
      throw AppFatalErrorUtils.___registerError(
          "Duplicate scalar '${scalar.name}' in '${getClassName(this)}'\n"
          "Double-check ${getClassName(this)}.defineShelfStructure() method");
    } else {
      __scalarMap[scalar.name] = scalar;
    }
    //
    scalar.shelf = this;
    if (scalar.registeredFilterModelName != null) {
      FilterModel? filterModel =
          _shelfStruct.filterModels[scalar.registeredFilterModelName!];
      if (filterModel == null) {
        throw AppFatalErrorUtils.___registerError(
            "FilterModel not found '${scalar.registeredFilterModelName}' in '${getClassName(this)}'\n"
            "Double-check ${getClassName(this)}.defineShelfStructure() method");
      }
      //
      //
      const Type filterPatchType = FilterPatch;
      final filterPatchBase = filterPatchType.toString();
      final filterPatchBF = filterModel.getFilterPatchType().toString();
      final filterPatchB = scalar.getFilterPatchType().toString();
      //
      if (filterPatchBF == filterPatchBase) {
        throw AppFatalErrorUtils.___registerError(
            "You need to create your own class that extends the '$filterPatchBase' class \n"
            "or use the 'EmptyFilterPatch' class to use in the '${getClassName(filterModel)}' declaration \n\n"
            " >> Currently, ${getClassName(filterModel)}<FILTER_PATCH> = <$filterPatchBF>");
      }
      //
      if (filterPatchBF != filterPatchB) {
        throw AppFatalErrorUtils.___registerError(
            "The Scalar and its FilterModel must have the same FILTER_PATCH type.\n\n"
            " >> ${getClassName(scalar)}<FILTER_PATCH> = <$filterPatchB> \n"
            " >> ${getClassName(filterModel)}<FILTER_PATCH> = <$filterPatchBF>");
      }
      // -----------------
      const Type filterCriteriaType = FilterCriteria;
      final filterCriteriaBase = filterCriteriaType.toString();
      final filterCriteriaBF = filterModel.getFilterCriteriaType().toString();
      final String filterCriteriaB = scalar.getFilterCriteriaType().toString();
      //
      if (filterCriteriaBF == filterCriteriaBase) {
        throw AppFatalErrorUtils.___registerError(
            "You need to create your own class that extends from '$filterCriteriaBase' "
            "as FILTER_CRITERIA for '${getClassName(filterModel)}'\n\n"
            " >> Currently, ${getClassName(filterModel)}<FILTER_CRITERIA> = <$filterCriteriaBF>");
      }
      //
      if (filterCriteriaBF != filterCriteriaB) {
        throw AppFatalErrorUtils.___registerError(
            "The Scalar and its Filter-Model must have the same FILTER_CRITERIA type. \n"
            " >> ${getClassName(scalar)}<FILTER_CRITERIA> = <$filterCriteriaB> \n"
            " >> ${getClassName(filterModel)}<FILTER_CRITERIA> = <$filterCriteriaBF>");
      }
      //
      filterModel._scalars.add(scalar);
      scalar._registeredOrDefaultFilterModel = filterModel;
    } else {
      FilterModel defaultFilterModel = _DefaultFilterModel(
        name: "${scalar.name}-@-default-scalar-filter-model",
        shelf: this,
      );
      defaultFilterModel._scalars.add(scalar);
      scalar._registeredOrDefaultFilterModel = defaultFilterModel;
      //
      _allFilterModels.add(defaultFilterModel);
      //
      const Type emptyFilterCriteriaType = EmptyFilterCriteria;
      final filterCriteriaEmpty = emptyFilterCriteriaType.toString();
      final filterCriteriaB = scalar.getFilterCriteriaType().toString();
      //
      if (filterCriteriaB != filterCriteriaEmpty) {
        throw AppFatalErrorUtils.___registerError(
            "Filter-Criteria of '${getClassName(scalar)}' scalar must be '$filterCriteriaEmpty' "
            "because this scalar does not have a FILTER_MODEL.\n\n"
            " >> Currently, ${getClassName(scalar)}<FILTER_CRITERIA> = <$filterCriteriaB>");
      }
    }
    //
    for (Scalar childScalar in scalar.childScalars) {
      __registerScalarCascade(childScalar);
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  void __registerBlockCascade(Block block) {
    if (__isBlockAlreadyBound(block)) {
      String existingOwnerInfo = __describeBoundBlock(block);
      throw AppFatalErrorUtils.___registerError(
          "Duplicate or reused Block instance '${getClassName(block)}' "
          "(name: '${block.name}') detected in '${getClassName(this)}'.\n"
          "This Block instance is already bound ($existingOwnerInfo).\n"
          "Always instantiate a new Block directly inside "
          "${getClassName(this)}.defineShelfStructure() and never reuse the same instance.");
    }
    if (__blockMap.containsKey(block.name)) {
      throw AppFatalErrorUtils.___registerError(
          "Duplicate block '${block.name}' in '${getClassName(this)}'\n"
          "Double-check ${getClassName(this)}.defineShelfStructure() method");
    } else {
      __blockMap[block.name] = block;
      if (block.formModel != null) {
        if (__isFormModelAlreadyBound(block.formModel!, block)) {
          String existingOwnerInfo = __describeBoundFormModel(block.formModel!);
          throw AppFatalErrorUtils.___registerError(
              "Duplicate or reused BlockFormModel instance '${getClassName(block.formModel)}' "
              "on Block '${block.name}' in '${getClassName(this)}'.\n"
              "This BlockFormModel instance is already bound ($existingOwnerInfo).\n"
              "Always instantiate a new BlockFormModel directly inside "
              "${getClassName(this)}.defineShelfStructure() and never reuse the same instance across Blocks.");
        }
        _allFormModels.add(block.formModel!);
      }
    }
    //
    block.shelf = this;
    if (block.registeredFilterModelName != null) {
      FilterModel? filterModel =
          _shelfStruct.filterModels[block.registeredFilterModelName!];
      if (filterModel == null) {
        throw AppFatalErrorUtils.___registerError(
            "FilterModel not found '${block.registeredFilterModelName}' in '${getClassName(this)}'\n"
            "Double-check ${getClassName(this)}.defineShelfStructure() method");
      }
      //
      //
      const Type filterPatchType = FilterPatch;
      final filterPatchBase = filterPatchType.toString();
      final filterPatchBF = filterModel.getFilterPatchType().toString();
      final filterPatchB = block.getFilterPatchType().toString();
      //
      if (filterPatchBF == filterPatchBase) {
        throw AppFatalErrorUtils.___registerError(
            "You need to create your own class that extends the '$filterPatchBase' class \n"
            "or use the 'EmptyFilterPatch' class to use in the '${getClassName(filterModel)}' declaration \n\n"
            " >> Currently, ${getClassName(filterModel)}<FILTER_PATCH> = <$filterPatchBF>");
      }
      //
      if (filterPatchBF != filterPatchB) {
        throw AppFatalErrorUtils.___registerError(
            "The Block and its FilterModel must have the same FILTER_PATCH type.\n\n"
            " >> ${getClassName(block)}<FILTER_PATCH> = <$filterPatchB> \n"
            " >> ${getClassName(filterModel)}<FILTER_PATCH> = <$filterPatchBF>");
      }
      // -----------------
      const Type filterCriteriaType = FilterCriteria;
      final filterCriteriaBase = filterCriteriaType.toString();
      final filterCriteriaBF = filterModel.getFilterCriteriaType().toString();
      final String filterCriteriaB = block.getFilterCriteriaType().toString();
      //
      if (filterCriteriaBF == filterCriteriaBase) {
        throw AppFatalErrorUtils.___registerError(
            "You need to create your own class that extends from '$filterCriteriaBase' "
            "as FILTER_CRITERIA for '${getClassName(filterModel)}'\n\n"
            " >> Currently, ${getClassName(filterModel)}<FILTER_CRITERIA> = <$filterCriteriaBF>");
      }
      //
      if (filterCriteriaBF != filterCriteriaB) {
        throw AppFatalErrorUtils.___registerError(
            "The Block and its Filter-Model must have the same FILTER_CRITERIA type. \n"
            " >> ${getClassName(block)}<FILTER_CRITERIA> = <$filterCriteriaB> \n"
            " >> ${getClassName(filterModel)}<FILTER_CRITERIA> = <$filterCriteriaBF>");
      }
      //
      filterModel._blocks.add(block);
      block._registeredOrDefaultFilterModel = filterModel;
    } else {
      FilterModel defaultFilterModel = _DefaultFilterModel(
        name: "${block.name}-@-default-block-filter-model",
        shelf: this,
      );
      defaultFilterModel._blocks.add(block);
      block._registeredOrDefaultFilterModel = defaultFilterModel;
      //
      _allFilterModels.add(defaultFilterModel);
      //
      const Type emptyFilterCriteriaType = EmptyFilterCriteria;
      final filterCriteriaEmpty = emptyFilterCriteriaType.toString();
      final filterCriteriaB = block.getFilterCriteriaType().toString();
      //
      if (filterCriteriaB != filterCriteriaEmpty) {
        throw AppFatalErrorUtils.___registerError(
            "Filter-Criteria of '${getClassName(block)}' block must be '$filterCriteriaEmpty' "
            "because this block does not have a FILTER_MODEL.\n\n"
            " >> Currently, ${getClassName(block)}<FILTER_CRITERIA> = <$filterCriteriaB>");
      }
    }
    //
    Type formPatchB = FormPatch;
    String formPatchTypeB = formPatchB.toString();
    String formPatchTypeStr = block.getFormPatchType().toString();

    if (formPatchTypeStr == formPatchTypeB) {
      throw AppFatalErrorUtils.___registerError(
          "You need to create your own class that extends the '$formPatchTypeB' class \n"
          "or use the 'EmptyFormPatch' class to use in the '${getClassName(block)}' declaration \n\n"
          " >> Currently, ${getClassName(block)}<FORM_PATCH> = <$formPatchTypeStr>");
    }
    //
    for (Block childBlock in block.childBlocks) {
      __registerBlockCascade(childBlock);
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  ///
  /// ```dart
  /// @override
  /// ShelfStructure defineShelfStructure() {
  ///   return ShelfStructure(
  ///     filterModels: {
  ///       Song02aFilterModel.filterName: Song02aFilterModel(),
  ///     },
  ///     blocks: [
  ///       Song02aBlock(
  ///         name: Song02aBlock.blkName,
  ///         description: null,
  ///         config: BlockConfig(),
  ///         filterModelName: Song02aFilterModel.filterName,
  ///         formModel: null,
  ///         childBlocks: [],
  ///       ),
  ///     ],
  ///   );
  /// }
  /// ```
  ///
  ShelfStructure defineShelfStructure();

  // ***************************************************************************
  // ***************************************************************************

  /// Evaluates whether this Shelf permits receiving external events from [sourceShelf].
  bool canAcceptEventFrom(Shelf sourceShelf) {
    return effectiveConfig.canAcceptEventFrom(sourceShelf.effectiveConfig);
  }

  // ***************************************************************************
  // ***************************************************************************
  // ***************************************************************************

  Scalar? findScalar(String scalarName) {
    return __scalarMap[scalarName];
  }

  // ***************************************************************************
  // ***************************************************************************

  Block? findBlock(String blockName) {
    return __blockMap[blockName];
  }

  // ***************************************************************************
  // ***************************************************************************

  LovModel? findLovModel(String lovName) {
    return __lovModelMap[lovName];
  }

  // ***************************************************************************
  // ***************************************************************************

  FilterModel? findFilterModel(String filterModelName) {
    return _shelfStruct.filterModels[filterModelName];
  }

  bool get isFullyPending {
    for (Scalar scalar in rootScalars) {
      if (!scalar.dataState.isPending) {
        return false;
      }
    }
    for (Block block in rootBlocks) {
      if (!block.dataState.isPending) {
        return false;
      }
    }
    return true;
  }

  Future<void> _unitExecutionStarter({
    required ExecutionTrace executionTrace,
    required ExecutionUnitType executionUnitType,
    required XShelf thisXShelf,
  }) async {
    __assertThisXShelf(thisXShelf);
    print("####### - _unitExecutionStarter (_ShelfStarterExecutionUnit)");
  }

  // ***************************************************************************
  // ***************************************************************************
  // ***************************************************************************

  // LOGIC: #0000 (Same as Activity.dispatchNaturalExecution())
  Future<void> _dispatchNaturalQuery({
    required ExecutionTrace executionTrace,
  }) async {
    debug._lazyLoadId++;
    //
    executionTrace.addInfo(
      codeId: "#002000",
      shortDesc:
          "Find lazy model-components (block, scalar or formModel) that are in a state where they need to query or load data.",
    );
    //
    // Natural Query:
    //
    final XShelf xShelf = _XShelfShelfNaturalQuery(shelf: shelf);
    try {
      executionTrace.addInfo(
        codeId: "#002100",
        shortDesc: "Create ${debugObjHtml(xShelf)} for <b>Natural-Load</b>.",
        note:
            "<b>XShelf</b> is a <b>RootQueueItem</b> and contains multiple <b>Execution Units</b>.",
      );
      executionTrace.addNonControllableCall(
        codeId: "#002120",
        caller: xShelf,
        methodName: "_initQueryExecutionUnits",
        suffixShortDesc: "",
      );
      //
      executionTrace.addInfo(
        codeId: "#002160",
        shortDesc:
            "Add ${debugObjHtml(xShelf)} (RootQueueItem) to <b>Root-Queue</b>.",
      );
      FlutterArtist._rootQueue._addXRootQueueItem(xRootQueueItem: xShelf);
      //
      executionTrace.addNonControllableCall(
        codeId: "#002200",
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

  // ***************************************************************************
  // ***************************************************************************

  // TODO: Rename (+ `Visible` in name)
  bool hasAccumulatedEvents() {
    for (Block block in blocks) {
      if (block.hasAccumulatedEvents()) {
        return true;
      }
    }
    for (Scalar scalar in scalars) {
      if (scalar.hasAccumulatedEvents()) {
        return true;
      }
    }
    return false;
  }

  bool hasPendingOrStaleMember({required bool requiresVisible}) {
    for (Block block in blocks) {
      if (block.isPendingOrStale(requiresVisible: requiresVisible)) {
        return true;
      }
    }
    for (Scalar scalar in scalars) {
      if (scalar.isPendingOrStale(requiresVisible: requiresVisible)) {
        return true;
      }
    }
    return false;
  }

  // ***************************************************************************
  // ***************************************************************************

  void _addShelfExternalReactionExecutionUnit({
    required ExecutionTrace executionTrace,
  }) {
    executionTrace.addInfo(
      codeId: "#052000",
      shortDesc:
          "Creating <b>$_XShelfShelfExternalReaction</b> for ${debugObjHtml(this)}..",
    );
    //
    final XShelf xShelf = _XShelfShelfExternalReaction(
      shelf: this,
    );
    //
    executionTrace.addInfo(
      codeId: "#052200",
      shortDesc: "Add ${debugObjHtml(xShelf)} to <b>RootQueue</b>.",
    );
    // IMPORTANT: No need to call "execute".
    FlutterArtist._rootQueue._addXRootQueueItem(xRootQueueItem: xShelf);
  }

  // OLD: `executeDelayedExternalReactionExecutionUnit`
  Future<ShelfDeferredEventExecutionResult>
      executeDelayedExternalReactionExecutionUnit() async {
    final executionTrace = FlutterArtist.codeFlowLogger._addMethodCall(
      ownerClassInstance: this,
      methodName: "executeDelayedExternalReactionExecutionUnit",
      parameters: null,
      isLibMethod: true,
    );
    //
    final bool checkBusyTrue = true;
    executionTrace.addNonControllableCall(
      codeId: "#068000",
      caller: this,
      methodName: "__checkBeforeExecuteDelayedExternalReaction",
      suffixShortDesc: "",
      parameters: {
        "checkBusy": checkBusyTrue,
      },
    );
    Actionable<ShelfDeferredEventExecutionPrecheck> actionable =
        __checkBeforeExecuteDelayedExternalReaction(
      checkBusy: checkBusyTrue,
    );
    //
    if (!actionable.yes) {
      // _createItemErrorCount++;
      final ErrorInfo? errorInfo = _addErrorLogActionable(
        executionTrace: executionTrace,
        traceStepCodeId: "#068100",
        prefixShortDesc: '__checkBeforeExecuteDelayedExternalReaction()',
        module: this,
        actionableFalse: actionable,
        showErrSnackBar: true,
        tipDocument: null,
      );
      return ShelfDeferredEventExecutionResult(
        precheck: actionable.errCode,
        errorInfo: actionable.errorInfo,
      );
    }
    _addShelfExternalReactionExecutionUnit(executionTrace: executionTrace);
    await FlutterArtist.executor._executeExecutionUnitQueue();
    return ShelfDeferredEventExecutionResult();
  }

  // ***************************************************************************
  // ***************************************************************************

  @_PrecheckMethod()
  Actionable<ShelfDeferredEventExecutionPrecheck>
      checkBeforeExecuteDelayedExternalReaction() {
    return __checkBeforeExecuteDelayedExternalReaction(checkBusy: true);
  }

  // ***************************************************************************

  @_PrecheckPrivateMethod()
  Actionable<ShelfDeferredEventExecutionPrecheck>
      __checkBeforeExecuteDelayedExternalReaction({
    required bool checkBusy,
  }) {
    return ShelfDeferredEventPrecheckUtils
        .checkBeforeExecuteDelayedExternalReaction(
      checkBusy: checkBusy,
      isBusy: FlutterArtist.executor.isBusy,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  @override
  String toString() {
    return "${getClassName(this)}($name)";
  }

  // ***************************************************************************
  // ***************************************************************************
  // ***************************************************************************

  void __assertThisXShelf(XShelf thisXShelf) {
    if (thisXShelf.shelf != this) {
      String message = "Error Assert shelf: ${thisXShelf.shelf} - $this";
      print("FATAL ERROR: $message");
      throw message;
    }
  }
}
