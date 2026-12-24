part of '../core.dart';

class FilterModelStructure {
  static const rootGroupName = "#ROOT-GROUP";

  final FilterCriteriaStructure criteriaStructure;
  final FilterConditionStructure conditionStructure;

  //
  final Map<String, FilterCriterionDef> __allCriterionDefMap = {};
  final Map<String, FilterCriterionDef> __allFieldDefMap = {};
  final Map<String, PlainFilterCriterionDef> __plainCriterionDefMap = {};
  final Map<String, OptFilterCriterionDef> __optCriterionDefMap = {};
  final Map<String, ManagedOptFilterCriterionDef> __managedOptCriterionDefMap =
      {};
  final Map<String, LookupOptFilterCriterionDef> __lookupOptCriterionDefMap =
      {};

  //
  // Condition Defs:
  //

  // String groupName.
  final Map<String, FilterConditionGroupDef> __conditionGroupDefMap = {};

  //
  // Condition Models:
  //
  late final FilterConditionGroupDef rootConditionGroupDef;

  //
  // Condition Models:
  //
  late final ConditionGroupModelImpl rootConditionGroupModel;

  // String tildeCriterionName.
  final Map<String, TildeFilterCriterionModel> _allCriterionModelMapX = {};

  // String patchTildeCriterionName.
  final Map<String, TildeFilterCriterionModel>
      _allCriterionModelByPatchNameMap = {};

  /// Root option criterion models (both ManagedOpt and LookupOpt).
  final List<OptTildeFilterCriterionModel> _rootOptCriterionModels = [];
  final List<PlainTildeFilterCriterionModel> _plainCriterionModels = [];
  final List<CalculatedTildeFilterCriterionModel> _calculatedCriterionModels =
      [];

  late final FilterModel filterModel;
  FilterDataState _draftFilterDataState = FilterDataStatePending();

  // ***************************************************************************

  FilterModelStructure({
    required this.criteriaStructure,
    required this.conditionStructure,
  }) {
    for (PlainFilterCriterionDef plainCriterionDef
        in criteriaStructure.plainCriterionDefs) {
      __initPlainCriterionDef(plainCriterionDef: plainCriterionDef);
    }
    //
    for (OptFilterCriterionDef optCriterionDef
        in criteriaStructure.allRootOptCriterionDefs) {
      __initOptFilterCriterionDefCascade(
        optCriterionDef: optCriterionDef,
        parent: null,
      );
    }
    // LAZY Property:
    rootConditionGroupDef = FilterConditionGroupDef._(
      groupName: rootGroupName,
      connector: conditionStructure.connector,
      conditionDefs: conditionStructure.conditionDefs,
    );
    // LAZY Property:
    rootConditionGroupModel = ConditionGroupModelImpl(
      groupName: rootGroupName,
      structure: this,
      connector: conditionStructure.connector,
    );
    // All defined tildeCriterionNames.
    final Set<String> allDefinedTildeCriterionNames = {};
    __calcAllDefinedTildeCriterionNames(
      conditionGroupDef: rootConditionGroupDef,
      allDefinedTildeCriterionNames: allDefinedTildeCriterionNames,
    );
    //
    for (FilterConditionDef conditionDef in conditionStructure.conditionDefs) {
      __initConditionCascade(
        allDefinedTildeCriterionNames: allDefinedTildeCriterionNames,
        conditionDef: conditionDef,
        parentGroupDef: rootConditionGroupDef,
        parentGroupModel: rootConditionGroupModel,
      );
    }
    //
    // Create Criterion Models:
    //
    for (PlainFilterCriterionDef criterionDef
        in criteriaStructure.plainCriterionDefs) {
      for (String tildeSuffix in criterionDef._tildeSuffixes) {
        __createPlainTildeCriterionModel(
          plainCriterionDef: criterionDef,
          tildeSuffix: tildeSuffix,
        );
      }
    }
    for (OptFilterCriterionDef rootOptDef
        in criteriaStructure.allRootOptCriterionDefs) {
      __createOptTildeCriterionModelCascade(
        optCriterionDef: rootOptDef,
        parentOptTildeCriterionModel: null,
      );
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  void __createPlainTildeCriterionModel({
    required PlainFilterCriterionDef plainCriterionDef,
    required String tildeSuffix,
  }) {
    final String tildeCriterionName = TildeObj.createNameTilde(
      baseName: plainCriterionDef.criterionBaseName,
      tildeSuffix: tildeSuffix,
    );
    final model = plainCriterionDef.createTildeCriterionModel(
      tildeCriterionName: tildeCriterionName,
      criterionName: plainCriterionDef.criterionBaseName,
      tildeSuffix: tildeSuffix,
    );
    if (_allCriterionModelByPatchNameMap
        .containsKey(model.patchTildeCriterionName)) {
      throw FilterCriterionDuplicateNameError(
        criterionBaseName: model.patchTildeCriterionName,
      );
    }
    _plainCriterionModels.add(model);
    _allCriterionModelMapX[tildeCriterionName] = model;
    _allCriterionModelByPatchNameMap[model.patchTildeCriterionName] = model;
  }

  // ***************************************************************************

  void __createOptTildeCriterionModelCascade({
    required OptFilterCriterionDef optCriterionDef,
    required OptTildeFilterCriterionModel? parentOptTildeCriterionModel,
  }) {
    for (String tildeSuffix in optCriterionDef._tildeSuffixes) {
      final String tildeCriterionName = TildeObj.createNameTilde(
        baseName: optCriterionDef.criterionBaseName,
        tildeSuffix: tildeSuffix,
      );
      //
      TildeCriterionConfig tildeCriterionConfig = optCriterionDef
          .findOrCreateTildeCriterionConfig(tildeSuffix: tildeSuffix);
      if (parentOptTildeCriterionModel != null &&
          parentOptTildeCriterionModel.parentMatchSuffix !=
              tildeCriterionConfig.parentMatchSuffix) {
        continue;
      }
      //
      final tildeCriterionModel = optCriterionDef.createTildeCriterionModel(
        tildeCriterionName: tildeCriterionName,
        patchTildeCriterionName: tildeCriterionConfig.patchTildeCriterionName,
        criterionName: optCriterionDef.criterionBaseName,
        tildeSuffix: tildeSuffix,
        defaultSettingPolicy: tildeCriterionConfig.defaultSettingPolicy,
        parentMatchSuffix: tildeCriterionConfig.parentMatchSuffix,
        parent: parentOptTildeCriterionModel,
      );
      if (_allCriterionModelByPatchNameMap
          .containsKey(tildeCriterionModel.patchTildeCriterionName)) {
        throw FilterCriterionDuplicateNameError(
          criterionBaseName: tildeCriterionModel.patchTildeCriterionName,
        );
      }
      //
      if (parentOptTildeCriterionModel == null) {
        _rootOptCriterionModels.add(tildeCriterionModel);
      } else {
        parentOptTildeCriterionModel._children.add(tildeCriterionModel);
      }
      //
      _allCriterionModelMapX[tildeCriterionName] = tildeCriterionModel;
      _allCriterionModelByPatchNameMap[
          tildeCriterionModel.patchTildeCriterionName] = tildeCriterionModel;
      //
      for (OptFilterCriterionDef childDef in optCriterionDef._children) {
        __createOptTildeCriterionModelCascade(
          optCriterionDef: childDef,
          parentOptTildeCriterionModel: tildeCriterionModel,
        );
      }
    }
  }

  // ***************************************************************************

  /// Finds a registered tilde criterion model by its effective [patchTildeCriterionName].
  TildeFilterCriterionModel? _getCriterionByPatchName(
    String patchTildeCriterionName,
  ) {
    return _allCriterionModelByPatchNameMap[patchTildeCriterionName];
  }

  /// Validates that all keys in a [FilterPatch] map to declared criteria.
  void _validatePatchTildeCriterionNames(
    Iterable<String> patchTildeCriterionNames,
  ) {
    for (final String patchName in patchTildeCriterionNames) {
      if (!_allCriterionModelByPatchNameMap.containsKey(patchName)) {
        final String validKeys =
            _allCriterionModelByPatchNameMap.keys.join(', ');
        throw DevError(
          errorMessage:
              "Unknown patchTildeCriterionName '$patchName' in ${getClassNameWithoutGenerics(filterModel)}. "
              "Valid patch criterion names are: [$validKeys].",
        );
      }
    }
  }

  // ***************************************************************************

  void __initPlainCriterionDef({
    required PlainFilterCriterionDef plainCriterionDef,
  }) {
    if (__allCriterionDefMap.containsKey(plainCriterionDef.criterionBaseName)) {
      throw FilterCriterionDuplicateNameError(
        criterionBaseName: plainCriterionDef.criterionBaseName,
      );
    }
    if (__allFieldDefMap.containsKey(plainCriterionDef.fieldName)) {
      throw FilterCriterionDuplicateFieldNameError(
        criterionBaseName: plainCriterionDef.criterionBaseName,
        fieldName: plainCriterionDef.fieldName,
      );
    }
    __allCriterionDefMap[plainCriterionDef.criterionBaseName] =
        plainCriterionDef;
    __allFieldDefMap[plainCriterionDef.fieldName] = plainCriterionDef;
    __plainCriterionDefMap[plainCriterionDef.criterionBaseName] =
        plainCriterionDef;
  }

  // ***************************************************************************

  void __initOptFilterCriterionDefCascade({
    required OptFilterCriterionDef optCriterionDef,
    required OptFilterCriterionDef? parent,
  }) {
    if (__allCriterionDefMap.containsKey(optCriterionDef.criterionBaseName)) {
      throw FilterCriterionDuplicateNameError(
        criterionBaseName: optCriterionDef.criterionBaseName,
      );
    }
    if (__allFieldDefMap.containsKey(optCriterionDef.fieldName)) {
      throw FilterCriterionDuplicateFieldNameError(
        criterionBaseName: optCriterionDef.criterionBaseName,
        fieldName: optCriterionDef.fieldName,
      );
    }
    // Init LAZY Property.
    optCriterionDef.parent = parent;
    __allCriterionDefMap[optCriterionDef.criterionBaseName] = optCriterionDef;
    __allFieldDefMap[optCriterionDef.fieldName] = optCriterionDef;
    __optCriterionDefMap[optCriterionDef.criterionBaseName] = optCriterionDef;
    if (optCriterionDef is ManagedOptFilterCriterionDef) {
      __managedOptCriterionDefMap[optCriterionDef.criterionBaseName] =
          optCriterionDef;
    } else if (optCriterionDef is LookupOptFilterCriterionDef) {
      __lookupOptCriterionDefMap[optCriterionDef.criterionBaseName] =
          optCriterionDef;
    }
    //
    for (OptFilterCriterionDef child in optCriterionDef._children) {
      __initOptFilterCriterionDefCascade(
        optCriterionDef: child,
        parent: optCriterionDef,
      );
    }
  }

  // ***************************************************************************

  void __calcAllDefinedTildeCriterionNames({
    required FilterConditionGroupDef conditionGroupDef,
    required Set<String> allDefinedTildeCriterionNames,
  }) {
    for (FilterConditionDef conditionDef in conditionGroupDef.conditionDefs) {
      if (conditionDef is FilterSimpleConditionDef) {
        allDefinedTildeCriterionNames.add(conditionDef.tildeCriterionName);
      } else if (conditionDef is FilterConditionGroupDef) {
        __calcAllDefinedTildeCriterionNames(
          conditionGroupDef: conditionDef,
          allDefinedTildeCriterionNames: allDefinedTildeCriterionNames,
        );
      } else {
        throw "Never Run";
      }
    }
  }

  // ***************************************************************************

  /// Captures an immutable snapshot of all committed tilde criterion values and
  /// managed option `XData` references.
  FilterModelSnapshot _captureSnapshot() {
    final Map<String, dynamic> values = {};
    final Map<String, XData?> xDataMap = {};

    for (final MapEntry<String, TildeFilterCriterionModel> entry
        in _allCriterionModelMapX.entries) {
      final TildeFilterCriterionModel criterion = entry.value;
      values[entry.key] = criterion._currentValue;
      if (criterion is ManagedOptTildeFilterCriterionModel) {
        xDataMap[entry.key] = criterion._currentXData;
      }
    }

    return _CapturedFilterModelSnapshot(
      values: values,
      xDataMap: xDataMap,
      hasUncommittedChanges: filterModel.hasUncommittedChanges,
      hasUncommittedCriteriaChanges: filterModel.hasUncommittedCriteriaChanges,
      isDirty: _isDirty(),
      draftDataState: filterModel.draftDataState,
      committedDataState: filterModel.committedDataState,
    );
  }

  // ***************************************************************************

  void __debugTildeCriterionNames({
    required OptFilterCriterionDef optCriterionDef,
  }) {
    optCriterionDef.printDebugSuffixes();
    for (OptFilterCriterionDef child in optCriterionDef._children) {
      __debugTildeCriterionNames(optCriterionDef: child);
    }
  }

  // ***************************************************************************

  void __validateConditionOperatorCompatibility({
    required FilterSimpleConditionDef conditionDef,
    required FilterCriterionDef criterionDef,
  }) {
    final bool isRangeCriterion =
        criterionDef is PlainFilterCriterionDef && criterionDef.isRange;
    final bool isMultiCriterion =
        (criterionDef is PlainFilterCriterionDef && criterionDef.isMulti) ||
            (criterionDef is OptFilterCriterionDef &&
                criterionDef.selectionMode == OptSelectionMode.multi);

    for (final FilterOperator op in conditionDef._supportedOperators) {
      if (isRangeCriterion && !op.isRange) {
        throw FilterConditionInvalidOperatorError(
          tildeCriterionName: conditionDef.tildeCriterionName,
          criterionBaseName: criterionDef.criterionBaseName,
          operator: op,
          reason:
              "Criterion '${criterionDef.criterionBaseName}' is declared with '.range(...)' "
              "and only supports range operators ('between', 'notBetween').",
        );
      }
      if (!isRangeCriterion && op.isRange) {
        throw FilterConditionInvalidOperatorError(
          tildeCriterionName: conditionDef.tildeCriterionName,
          criterionBaseName: criterionDef.criterionBaseName,
          operator: op,
          reason:
              "Range operator '${op.text}' requires a criterion declared with "
              "'PlainFilterCriterionDef.range(...)'.",
        );
      }
      if (isMultiCriterion && !op.isCollection) {
        throw FilterConditionInvalidOperatorError(
          tildeCriterionName: conditionDef.tildeCriterionName,
          criterionBaseName: criterionDef.criterionBaseName,
          operator: op,
          reason:
              "Multi-value criterion '${criterionDef.criterionBaseName}' only supports "
              "collection operators ('in', 'notIn').",
        );
      }
      if (!isMultiCriterion && op.isCollection) {
        throw FilterConditionInvalidOperatorError(
          tildeCriterionName: conditionDef.tildeCriterionName,
          criterionBaseName: criterionDef.criterionBaseName,
          operator: op,
          reason:
              "Collection operator '${op.text}' requires a multi-value criterion "
              "('PlainFilterCriterionDef.multi(...)' or '.multiSelection(...)').",
        );
      }
    }
  }

  // ***************************************************************************

  void __initConditionCascade({
    required Set<String> allDefinedTildeCriterionNames,
    required final FilterConditionDef conditionDef,
    required final FilterConditionGroupDef parentGroupDef,
    required final ConditionGroupModelImpl parentGroupModel,
  }) {
    if (conditionDef is FilterSimpleConditionDef) {
      // LAZY Initial.
      conditionDef.__group = parentGroupDef;
      //
      final FilterCriterionDef? criterionDef =
          __allCriterionDefMap[conditionDef.criterionName];
      if (criterionDef == null) {
        throw TildeFilterCriterionBaseCriterionNotFoundError(
          criterionBaseName: conditionDef.criterionName,
          tildeCriterionName: conditionDef.tildeCriterionName,
        );
      }
      __validateConditionOperatorCompatibility(
        conditionDef: conditionDef,
        criterionDef: criterionDef,
      );
      // LAZY Property:
      conditionDef.criterionDef = criterionDef;
      criterionDef._tildeSuffixes.add(conditionDef.tildeSuffix);
      //
      if (criterionDef is OptFilterCriterionDef) {
        TildeCriterionConfig tildeCriterionConfig =
            criterionDef.findOrCreateTildeCriterionConfig(
          tildeSuffix: conditionDef.tildeSuffix,
        );
        OptFilterCriterionDef? p = criterionDef;
        while (true) {
          p = p?.parent;
          if (p == null) {
            break;
          }
          String nameTildeParent = TildeObj.createNameTilde(
            baseName: p.criterionBaseName,
            tildeSuffix: tildeCriterionConfig.parentMatchSuffix,
          );
          if (allDefinedTildeCriterionNames.contains(nameTildeParent)) {
            break;
          }
          p._tildeSuffixes.add(tildeCriterionConfig.parentMatchSuffix);
        }
      }
      //
      ConditionModelImpl conditionModel = ConditionModelImpl(
        structure: this,
        criterionName: conditionDef.criterionName,
        tildeCriterionName: conditionDef.tildeCriterionName,
        criterionDef: conditionDef.criterionDef,
        operator: conditionDef.operator,
        supportedOperators: conditionDef._supportedOperators,
        emptyPolicy: conditionDef.emptyPolicy,
        treatEmptyAsNull: conditionDef.treatEmptyAsNull,
      );
      parentGroupModel._conditions.add(conditionModel);
    } else if (conditionDef is FilterConditionGroupDef) {
      // LAZY Initial.
      conditionDef.__group = parentGroupDef;
      if (__conditionGroupDefMap.containsKey(conditionDef.groupName)) {
        throw FilterConditionGroupDuplicateNameError(
          groupName: conditionDef.groupName,
        );
      }
      __conditionGroupDefMap[conditionDef.groupName] = conditionDef;
      ConditionGroupModelImpl conditionGroupModel = ConditionGroupModelImpl(
        structure: this,
        groupName: conditionDef.groupName,
        connector: conditionDef.connector,
      );
      parentGroupModel._conditions.add(conditionGroupModel);
      //
      for (FilterConditionDef childConditionDef in conditionDef.conditionDefs) {
        __initConditionCascade(
          allDefinedTildeCriterionNames: allDefinedTildeCriterionNames,
          conditionDef: childConditionDef,
          parentGroupDef: conditionDef,
          parentGroupModel: conditionGroupModel,
        );
      }
    } else {
      throw "Never Run";
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  List<OptTildeFilterCriterionModel> get allOptCriteria {
    return _allCriterionModelMapX.values
        .whereType<OptTildeFilterCriterionModel>()
        .cast<OptTildeFilterCriterionModel>()
        .toList();
  }

  // SAME-AS: #0007 (formModelStructure.allManagedOptProps)
  List<ManagedOptTildeFilterCriterionModel> get allManagedOptCriteria {
    return _allCriterionModelMapX.values
        .whereType<ManagedOptTildeFilterCriterionModel>()
        .cast<ManagedOptTildeFilterCriterionModel>()
        .toList();
  }

  List<LookupOptTildeFilterCriterionModel> get allLookupOptCriteria {
    return _allCriterionModelMapX.values
        .whereType<LookupOptTildeFilterCriterionModel>()
        .cast<LookupOptTildeFilterCriterionModel>()
        .toList();
  }

  // ***************************************************************************
  // ***************************************************************************

  dynamic _getCurrentCriterionValue({required String tildeCriterionName}) {
    TildeFilterCriterionModel? criterion =
        _allCriterionModelMapX[tildeCriterionName];
    if (criterion != null) {
      return criterion._currentValue;
    }
    return null;
  }

  // ***************************************************************************
  // ***************************************************************************

  Map<String, dynamic> get _initialCriteriaValues {
    return _allCriterionModelMapX.map((k, v) => MapEntry(k, v._initialValue));
  }

  Map<String, dynamic> get _currentCriteriaValues {
    return _allCriterionModelMapX.map((k, v) => MapEntry(k, v._currentValue));
  }

  Map<String, dynamic> get _tempCriteriaValues {
    return _allCriterionModelMapX
        .map((k, v) => MapEntry(k, v._tempCurrentValue));
  }

  @DebugMethodAnnotation()
  Map<String, dynamic> get debugInitialCriteriaValues => _initialCriteriaValues;

  @DebugMethodAnnotation()
  Map<String, dynamic> get debugCurrentCriteriaValues => _currentCriteriaValues;

  @DebugMethodAnnotation()
  List<OptTildeFilterCriterionModel> get debugRootOptCriteria =>
      _rootOptCriterionModels;

  @DebugMethodAnnotation()
  List<ManagedOptTildeFilterCriterionModel> get debugRootManagedOptCriteria =>
      _rootOptCriterionModels
          .whereType<ManagedOptTildeFilterCriterionModel>()
          .toList();

  @DebugMethodAnnotation()
  List<LookupOptTildeFilterCriterionModel> get debugRootLookupOptCriteria =>
      _rootOptCriterionModels
          .whereType<LookupOptTildeFilterCriterionModel>()
          .toList();

  @DebugMethodAnnotation()
  List<PlainTildeFilterCriterionModel<dynamic>> get debugPlainCriteria =>
      _plainCriterionModels;

  // ***************************************************************************
  // ***************************************************************************

  void _setDraftFilterDataState(FilterDataState filterDataState) {
    _draftFilterDataState = filterDataState;
  }

  // ***************************************************************************
  // ***************************************************************************

  void _updateTempToReal() {
    for (TildeFilterCriterionModel criterion in _allCriterionModelMapX.values) {
      criterion._currentValue = criterion._tempCurrentValue;
      criterion._currentXData = criterion._tempCurrentXData;
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  OptTildeFilterCriterionModel? _getOptFilterCriterion(
      String optTildeCriterionName) {
    TildeFilterCriterionModel? criterion =
        _allCriterionModelMapX[optTildeCriterionName];
    if (criterion is OptTildeFilterCriterionModel) {
      return criterion;
    }
    return null;
  }

  ManagedOptTildeFilterCriterionModel? _getManagedOptFilterCriterion(
      String managedOptTildeCriterionName) {
    TildeFilterCriterionModel? criterion =
        _allCriterionModelMapX[managedOptTildeCriterionName];
    if (criterion is ManagedOptTildeFilterCriterionModel) {
      return criterion;
    }
    return null;
  }

  LookupOptTildeFilterCriterionModel? _getLookupOptFilterCriterion(
      String lookupOptTildeCriterionName) {
    TildeFilterCriterionModel? criterion =
        _allCriterionModelMapX[lookupOptTildeCriterionName];
    if (criterion is LookupOptTildeFilterCriterionModel) {
      return criterion;
    }
    return null;
  }

  // ***************************************************************************
  // ***************************************************************************

  PlainTildeFilterCriterionModel? _getPlainFilterCriterion(
      String tildeCriterionName) {
    TildeFilterCriterionModel? criterion =
        _allCriterionModelMapX[tildeCriterionName];
    if (criterion is PlainTildeFilterCriterionModel) {
      return criterion;
    }
    return null;
  }

  // ***************************************************************************
  // ***************************************************************************

  bool _isOptFilterCriterion(String tildeCriterionName) {
    return _getOptFilterCriterion(tildeCriterionName) != null;
  }

  bool _isManagedOptFilterCriterion(String tildeCriterionName) {
    return _getManagedOptFilterCriterion(tildeCriterionName) != null;
  }

  bool _isLookupOptFilterCriterion(String tildeCriterionName) {
    return _getLookupOptFilterCriterion(tildeCriterionName) != null;
  }

  // ***************************************************************************
  // ***************************************************************************

  void _setupTemporaryStateForNewActivity({
    required FilterActivityType activityType,
    required Map<String, dynamic> formKeyInstantValues,
  }) {
    __addCriteriaIfNeed(
      tildeCriterionNames: formKeyInstantValues.keys.toList(),
    );
    //
    for (TildeFilterCriterionModel criterion in _allCriterionModelMapX.values) {
      criterion._tempCurrentValue = criterion._currentValue;
      criterion._tempCurrentXData = criterion._currentXData;
      criterion._tempInitialValue = criterion._initialValue;
      criterion._tempInitialXData = criterion._initialXData;
      //
      if (activityType == FilterActivityType.updateFromFilterPanel) {
        if (formKeyInstantValues.containsKey(criterion.tildeCriterionName)) {
          if (criterion is PlainTildeFilterCriterionModel) {
            criterion._tempCurrentValue =
                formKeyInstantValues[criterion.tildeCriterionName];
          }
        }
      }
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  dynamic _getTempCurrentCriterionValue({required String tildeCriterionName}) {
    TildeFilterCriterionModel? criterion =
        _allCriterionModelMapX[tildeCriterionName];
    return criterion?._tempCurrentValue;
  }

  // ***************************************************************************
  // ***************************************************************************

  void _updateChildrenOptValueToNullCascade({
    required OptTildeFilterCriterionModel optCriterion,
  }) {
    for (OptTildeFilterCriterionModel child in optCriterion.children) {
      child._tempCurrentValue = null;
      child._tempCurrentXData = null;
      //
      _updateChildrenOptValueToNullCascade(optCriterion: child);
    }
  }

  void _updateChildrenManagedOptValueToNullCascade({
    required ManagedOptTildeFilterCriterionModel managedOptCriterion,
  }) {
    _updateChildrenOptValueToNullCascade(optCriterion: managedOptCriterion);
  }

  // ***************************************************************************
  // ***************************************************************************

  XData? _getTempManagedOptCriterionXData(String tildeCriterionName) {
    TildeFilterCriterionModel? criterion =
        _allCriterionModelMapX[tildeCriterionName];
    if (criterion == null) {
      return null;
    }
    if (criterion is ManagedOptTildeFilterCriterionModel) {
      return criterion._tempCurrentXData;
    }
    return null;
  }

  // ***************************************************************************
  // ***************************************************************************

  XData? _getManagedOptTildeCriterionXData(String tildeCriterionName) {
    TildeFilterCriterionModel? criterion =
        _allCriterionModelMapX[tildeCriterionName];
    if (criterion == null) {
      return null;
    }
    if (criterion is ManagedOptTildeFilterCriterionModel) {
      return criterion._currentXData;
    }
    return null;
  }

  // ***************************************************************************
  // ***************************************************************************

  void _updateCriteriaTempValues(Map<String, dynamic> criterionValues) {
    __addCriteriaIfNeed(
      tildeCriterionNames: criterionValues.keys.toList(),
    );
    //
    final candidateUpdateValues = {...criterionValues};
    //
    // IMPORTANT:
    // Update data for FilterModelStructure. From ROOTs to LEAVES.
    // (***):
    // And Update children-OptCriterion data to null if parent-Value is null or not selected.
    //
    for (TildeFilterCriterionModel criterion in _allCriterionModelMapX.values) {
      criterion._candidateUpdateValue = null;
      criterion._valueUpdated = false;
      criterion._markTempDirty = false;
    }
    //
    for (String tildeCriterionName in candidateUpdateValues.keys) {
      TildeFilterCriterionModel? criterion =
          _allCriterionModelMapX[tildeCriterionName];
      if (criterion != null) {
        criterion._markTempDirty = true;
      }
    }
    //
    for (OptTildeFilterCriterionModel rootCriterion
        in _rootOptCriterionModels) {
      rootCriterion._updateTempValueCascade(
        updateValues: candidateUpdateValues,
      );
    }
    for (PlainTildeFilterCriterionModel plainCriterion
        in _plainCriterionModels) {
      plainCriterion._updateTempValue(
        updateValues: candidateUpdateValues,
      );
    }
    // Apply to all _markTempDirty Criterion:
    for (TildeFilterCriterionModel criterion in _allCriterionModelMapX.values) {
      if (criterion._markTempDirty) {
        criterion._tempCurrentValue = criterion._candidateUpdateValue;
      }
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  void __addCriteriaIfNeed({required List<String> tildeCriterionNames}) {
    for (String tildeCriterionName in tildeCriterionNames) {
      TildeFilterCriterionModel? criterion =
          _allCriterionModelMapX[tildeCriterionName];
      if (criterion == null) {
        // Unregistered criterion name ignored.
      }
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  void _createAndAddNewPlainCriterion({
    required String tildeCriterionName,
    required String criterionName,
    required String tildeSuffix,
    required bool markTempDirty,
  }) {
    if (_allCriterionModelMapX.containsKey(tildeCriterionName)) {
      return;
    }
    PlainTildeFilterCriterionModel? newPlainCriterion =
        PlainSvTildeFilterCriterionModel(
      tildeCriterionName: tildeCriterionName,
      criterionName: criterionName,
      tildeSuffix: tildeSuffix,
    );
    __initPlainCriterion(
      newPlainCriterion: newPlainCriterion,
      markTempDirty: markTempDirty,
    );
  }

  void __initPlainCriterion({
    required PlainTildeFilterCriterionModel newPlainCriterion,
    required bool markTempDirty,
  }) {
    newPlainCriterion._structure = this;
    newPlainCriterion._markTempDirty = markTempDirty;
    _allCriterionModelMapX[newPlainCriterion.tildeCriterionName] =
        newPlainCriterion;
    _allCriterionModelByPatchNameMap[
        newPlainCriterion.patchTildeCriterionName] = newPlainCriterion;
    _plainCriterionModels.add(newPlainCriterion);
  }

  // ***************************************************************************
  // ***************************************************************************

  void __initCalculatedCriterion({
    required CalculatedTildeFilterCriterionModel newCalculatedCriterion,
    required bool markTempDirty,
  }) {
    newCalculatedCriterion._structure = this;
    newCalculatedCriterion._markTempDirty = markTempDirty;
    _allCriterionModelMapX[newCalculatedCriterion.tildeCriterionName] =
        newCalculatedCriterion;
    _allCriterionModelByPatchNameMap[newCalculatedCriterion
        .patchTildeCriterionName] = newCalculatedCriterion;
    _calculatedCriterionModels.add(newCalculatedCriterion);
  }

  // ***************************************************************************
  // ***************************************************************************

  void _setTempManagedOptCriterionXData({
    required String managedOptTildeCriterionName,
    required XData? managedOptXData,
  }) {
    TildeFilterCriterionModel? criterion =
        _allCriterionModelMapX[managedOptTildeCriterionName];
    if (criterion == null) {
      throw AppError(
          errorMessage: 'No Criterion "$managedOptTildeCriterionName"');
    }
    if (criterion is ManagedOptTildeFilterCriterionModel) {
      criterion._tempCurrentXData = managedOptXData;
    } else {
      throw AppError(
          errorMessage:
              'Invalid Criterion "$managedOptTildeCriterionName", it must be $ManagedOptTildeFilterCriterionModel');
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  void _setTempPlainCriterionValue({
    required String tildeCriterionName,
    required Object? value,
  }) {
    TildeFilterCriterionModel? criterion =
        _allCriterionModelMapX[tildeCriterionName];
    if (criterion == null) {
      throw AppError(
        errorMessage: 'No tildeCriterionName "$tildeCriterionName"',
        errorDetails: null,
      );
    } else if (criterion is! PlainTildeFilterCriterionModel) {
      throw AppError(
        errorMessage:
            '"$tildeCriterionName" is not $PlainTildeFilterCriterionModel',
        errorDetails: null,
      );
    }
    criterion._tempCurrentValue = value;
  }

  // ***************************************************************************
  // ***************************************************************************

  bool _isDirty() {
    for (TildeFilterCriterionModel criterion in _allCriterionModelMapX.values) {
      bool dirty = criterion.isDirty();
      if (dirty) {
        return true;
      }
    }
    return false;
  }

  // ***************************************************************************
  // ***************************************************************************

  void _printTemporaryInfo(String prefix) {
    print("\n\n--------------------------------------------------------------");
    print(" ---> $prefix");
    for (OptTildeFilterCriterionModel rootItem in _rootOptCriterionModels) {
      rootItem._printTempInfoCascade(indentFactor: 1);
    }
    print("--------------------------------------------------------------\n\n");
  }

  // ***************************************************************************
  // ***************************************************************************

  OptTildeFilterCriterionModel? _findOptFilterCriterion({
    required String optTildeCriterionName,
  }) {
    TildeFilterCriterionModel? criterion =
        _allCriterionModelMapX[optTildeCriterionName];
    if (criterion is OptTildeFilterCriterionModel) {
      return criterion;
    }
    return null;
  }

  ManagedOptTildeFilterCriterionModel? _findManagedOptFilterCriterion({
    required String managedOptTildeCriterionName,
  }) {
    TildeFilterCriterionModel? criterion =
        _allCriterionModelMapX[managedOptTildeCriterionName];
    if (criterion is ManagedOptTildeFilterCriterionModel) {
      return criterion;
    }
    return null;
  }

  LookupOptTildeFilterCriterionModel? _findLookupOptFilterCriterion({
    required String lookupOptTildeCriterionName,
  }) {
    TildeFilterCriterionModel? criterion =
        _allCriterionModelMapX[lookupOptTildeCriterionName];
    if (criterion is LookupOptTildeFilterCriterionModel) {
      return criterion;
    }
    return null;
  }

  int _debugGetManagedOptCriterionLoadCount({
    required String managedOptTildeCriterionName,
  }) {
    ManagedOptTildeFilterCriterionModel? criterion =
        _findManagedOptFilterCriterion(
      managedOptTildeCriterionName: managedOptTildeCriterionName,
    );
    return criterion?._loadCount ?? 0;
  }
}
