part of '../../core.dart';

/// Defines the structural schema, field definitions, and hierarchical relationships
/// of a form model.
///
/// [FormModelStructure] acts as the declarative blueprint for all form fields,
/// categorizing them into:
/// - **Plain Properties** ([PlainFormPropDef]): Discrete values such as text,
///   integers, booleans, dates, or files that do not require option dataset lookups.
/// - **Option Properties** ([OptFormPropDef]): Selection-based properties
///   supporting single-selection, multi-selection, and hierarchical cascading
///   dependencies between parent and child options, subdivided into:
///     - [ManagedOptFormPropDef]: Backed by form-managed datasets ([XData]).
///     - [LookupOptFormPropDef]: Backed by external lookups (e.g., LOV, Autocomplete).
class FormModelStructure {
  //
  // Prop Defs:
  //
  /// List of plain property definitions registered for this form structure.
  final List<PlainFormPropDef> __plainPropDefs;

  /// List of root option property definitions registered for this form structure
  /// (includes both [ManagedOptFormPropDef] and [LookupOptFormPropDef]).
  final List<OptFormPropDef> __rootOptPropDefs;

  /// Combined map of all property definitions mapped by their unique names.
  final Map<String, FormPropDef> __allPropDefMap = {};

  /// Combined map of all property definitions mapped by their effective patch names.
  final Map<String, FormPropDef> __allPropDefByPatchNameMap = {};

  /// Map of plain property definitions mapped by their unique names.
  final Map<String, PlainFormPropDef> __plainPropDefMap = {};

  /// Map of all option property definitions mapped by their unique names.
  final Map<String, OptFormPropDef> __optPropDefMap = {};

  /// Map of managed-option property definitions mapped by their unique names.
  final Map<String, ManagedOptFormPropDef> __managedOptPropDefMap = {};

  /// Map of lookup-option property definitions mapped by their unique names.
  final Map<String, LookupOptFormPropDef> __lookupOptPropDefMap = {};

  //
  // FormPropModels:
  //
  /// Map of all instantiated property models mapped by their unique names.
  final Map<String, FormPropModel> _allPropModelMapX = {};

  /// Map of all instantiated property models mapped by their effective patch names.
  final Map<String, FormPropModel> _allPropModelByPatchNameMap = {};

  /// List of root option property models (both managed-opt and lookup-opt).
  final List<OptFormPropModel> _rootOptPropModels = [];

  /// List of root managed-option property models.
  final List<ManagedOptFormPropModel> _rootManagedOptPropModels = [];

  /// List of root lookup-option property models.
  final List<LookupOptFormPropModel> _rootLookupOptPropModels = [];

  /// List of plain property models.
  final List<PlainFormPropModel> _plainPropModels = [];

  /// List of calculated property models.
  final List<CalculatedFormPropModel> _calculatedPropModels = [];

  //

  /// Flag indicating whether the form has been marked as dirty manually.
  bool __manualDirty = false;

  /// Flag indicating whether the form is currently running in temporary mode.
  bool __isTempMode = false;

  /// Public getter to check if the form is in temporary mode.
  bool get isTempMode => __isTempMode;

  /// The reference to the parent base form model.
  late final BaseFormModel formModel;

  /// Flag indicating whether the form has just been initialized.
  bool _justInitialized = false;

  /// Flag indicating whether the initial form data is fully ready.
  bool _formInitialDataReady = false;

  /// The internal mode of the form (e.g., creation, edit, none).
  InternalFormMode _internalFormMode = InternalFormMode.none;

  /// The current state of the form data loading/processing.
  FormDataState _formDataState = FormDataStateNone();

  /// Public getter for the current form data state.
  FormDataState get formDataState => _formDataState;

  /// Stores global error information for the form if any.
  FormErrorInfo? __formErrorInfo;

  /// Checks whether the current form is in creation mode (is a new item).
  bool get isNew => _internalFormMode == InternalFormMode.creation;

  /// True when the current creation-mode form was created by duplicating an
  /// existing item and has not been saved, reset, or cleared yet.
  bool _isDuplicatedDraft = false;

  /// Whether the active form is a duplicated draft waiting to be saved.
  bool get isDuplicatedDraft =>
      _internalFormMode == InternalFormMode.creation && _isDuplicatedDraft;

  void _setDuplicatedDraft(bool value) {
    _isDuplicatedDraft = value;
  }

  /// Initializes the form model structure with plain and option property definitions.
  ///
  /// [optPropDefs] accepts root [OptFormPropDef] nodes, including both
  /// [ManagedOptFormPropDef] and [LookupOptFormPropDef], which can be nested
  /// as parent-child cascades in any combination.
  FormModelStructure({
    required List<PlainFormPropDef> plainPropDefs,
    List<OptFormPropDef> optPropDefs = const [],
  })  : __plainPropDefs = [...plainPropDefs],
        __rootOptPropDefs = [...optPropDefs] {
    // Initialize plain property definitions
    for (PlainFormPropDef plainPropDef in plainPropDefs) {
      __initPlainPropDef(plainPropDef: plainPropDef);
    }
    //
    // Initialize option property definitions recursively (cascade)
    for (OptFormPropDef optPropDef in optPropDefs) {
      __initOptPropDefCascade(
        optPropDef: optPropDef,
        parent: null,
      );
    }
    //
    // Create Prop Models:
    //
    // Instantiate models for all plain property definitions
    for (PlainFormPropDef propDef in __plainPropDefs) {
      __createPlainFormPropModel(
        plainPropDef: propDef,
      );
    }
    // Instantiate models for all option property definitions recursively
    for (OptFormPropDef rootOptDef in __rootOptPropDefs) {
      __createOptFormPropModelCascade(
        optPropDef: rootOptDef,
        parentOptModel: null,
      );
    }
  }

  // ***************************************************************************

  /// Initializes a single plain property definition and checks for name duplicates.
  void __initPlainPropDef({
    required PlainFormPropDef plainPropDef,
  }) {
    if (__allPropDefMap.containsKey(plainPropDef.propName)) {
      throw FormPropDuplicateNameError(
        propName: plainPropDef.propName,
      );
    }
    final String effectivePatchName = plainPropDef.effectivePatchPropName;
    if (__allPropDefByPatchNameMap.containsKey(effectivePatchName)) {
      throw FormPropDuplicateNameError(
        propName: effectivePatchName,
      );
    }
    __allPropDefMap[plainPropDef.propName] = plainPropDef;
    __allPropDefByPatchNameMap[effectivePatchName] = plainPropDef;
    __plainPropDefMap[plainPropDef.propName] = plainPropDef;
  }

  // ***************************************************************************

  /// Recursively initializes option property definitions (managed or lookup)
  /// and links parent-child relationships.
  void __initOptPropDefCascade({
    required OptFormPropDef optPropDef,
    required OptFormPropDef? parent,
  }) {
    if (__allPropDefMap.containsKey(optPropDef.propName)) {
      throw FormPropDuplicateNameError(
        propName: optPropDef.propName,
      );
    }
    final String effectivePatchName = optPropDef.effectivePatchPropName;
    if (__allPropDefByPatchNameMap.containsKey(effectivePatchName)) {
      throw FormPropDuplicateNameError(
        propName: effectivePatchName,
      );
    }
    // Init LAZY Property.
    optPropDef.parent = parent;
    __allPropDefMap[optPropDef.propName] = optPropDef;
    __allPropDefByPatchNameMap[effectivePatchName] = optPropDef;
    __optPropDefMap[optPropDef.propName] = optPropDef;
    if (optPropDef is ManagedOptFormPropDef) {
      __managedOptPropDefMap[optPropDef.propName] = optPropDef;
    } else if (optPropDef is LookupOptFormPropDef) {
      __lookupOptPropDefMap[optPropDef.propName] = optPropDef;
    }
    //
    for (OptFormPropDef child in optPropDef._children) {
      __initOptPropDefCascade(
        optPropDef: child,
        parent: optPropDef,
      );
    }
  }

  // ***************************************************************************
  // ***************************************************************************
  /// Captures an immutable snapshot of all committed property values and
  /// managed option `XData` references.
  FormModelSnapshot _captureSnapshot() {
    final Map<String, dynamic> values = {};
    final Map<String, XData?> xDataMap = {};

    for (final MapEntry<String, FormPropModel> entry
        in _allPropModelMapX.entries) {
      final FormPropModel prop = entry.value;
      values[entry.key] = prop._currentValue;
      if (prop is ManagedOptFormPropModel) {
        xDataMap[entry.key] = prop._currentXData;
      }
    }

    return _CapturedFormModelSnapshot(
      values: values,
      xDataMap: xDataMap,
      formMode: formModel.formMode,
      isDirty: _isDirty(),
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Clears values for properties marked with `copyOnDuplicate: false`
  /// and returns the cleared property names mapped to `null` for UI patching.
  Map<String, dynamic> _clearNonDuplicatedProps() {
    final Map<String, dynamic> clearedMap = {};
    for (final FormPropModel prop in _allPropModelMapX.values) {
      if (!prop.copyOnDuplicate) {
        prop._currentValue = null;
        prop._initialValue = null;
        clearedMap[prop.propName] = null;
      }
    }
    return clearedMap;
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Creates and registers a plain form property model from its definition.
  void __createPlainFormPropModel({
    required PlainFormPropDef plainPropDef,
  }) {
    final model = plainPropDef.createModel(
      propName: plainPropDef.propName,
    );
    _plainPropModels.add(model);
    _allPropModelMapX[plainPropDef.propName] = model;
    _allPropModelByPatchNameMap[model.patchPropName] = model;
  }

  // ***************************************************************************

  /// Recursively creates and registers option form property models (managed or lookup).
  void __createOptFormPropModelCascade({
    required OptFormPropDef optPropDef,
    required OptFormPropModel? parentOptModel,
  }) {
    final model = optPropDef.createModel(
      propName: optPropDef.propName,
      parent: parentOptModel,
    );
    if (parentOptModel == null) {
      _rootOptPropModels.add(model);
      if (model is ManagedOptFormPropModel) {
        _rootManagedOptPropModels.add(model);
      } else if (model is LookupOptFormPropModel) {
        _rootLookupOptPropModels.add(model);
      }
    }
    parentOptModel?._children.add(model);
    //
    _allPropModelMapX[optPropDef.propName] = model;
    _allPropModelByPatchNameMap[model.patchPropName] = model;
    for (OptFormPropDef childDef in optPropDef._children) {
      __createOptFormPropModelCascade(
        optPropDef: childDef,
        parentOptModel: model,
      );
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Finds a registered property model by its effective [patchPropName].
  FormPropModel? _getPropByPatchName(String patchPropName) {
    return _allPropModelByPatchNameMap[patchPropName];
  }

  /// Validates that all keys in a [FormPatch] map to declared properties.
  void _validatePatchPropNames(Iterable<String> patchPropNames) {
    for (final String patchPropName in patchPropNames) {
      if (!_allPropModelByPatchNameMap.containsKey(patchPropName)) {
        final String validKeys = _allPropModelByPatchNameMap.keys.join(', ');
        throw DevError(
          errorMessage:
              "Unknown patchPropName '$patchPropName' in ${getClassNameWithoutGenerics(formModel)}. "
              "Valid patch property names are: [$validKeys].",
        );
      }
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Retrieves the active form error information from any property or global scope.
  FormErrorInfo? get formErrorInfo {
    for (String propName in _allPropModelMapX.keys) {
      FormPropModel prop = _allPropModelMapX[propName]!;
      if (prop._formErrorInfo != null) {
        return prop._formErrorInfo;
      }
    }
    return __formErrorInfo;
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Clears error information across all properties and the global form scope.
  void _clearFormError() {
    for (String propName in _allPropModelMapX.keys) {
      FormPropModel prop = _allPropModelMapX[propName]!;
      prop._formErrorInfo = null;
    }
    __formErrorInfo = null;
  }

  /// Sets error information for a specific property or globally if no property name is specified.
  void _setFormError(FormErrorInfo formErrorInfo) {
    if (formErrorInfo.propName == null) {
      __formErrorInfo = formErrorInfo;
    } else {
      FormPropModel? prop = _allPropModelMapX[formErrorInfo.propName!];
      prop?._formErrorInfo = formErrorInfo;
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Retrieves a list of all option property models (managed + lookup) in the form.
  List<OptFormPropModel> get allOptProps {
    return _allPropModelMapX.values
        .whereType<OptFormPropModel>()
        .cast<OptFormPropModel>()
        .toList();
  }

  // SAME-AS: #0007 (filterModelStructure.allManagedOptCriteria)
  /// Retrieves a list of all managed-option property models in the form.
  List<ManagedOptFormPropModel> get allManagedOptProps {
    return _allPropModelMapX.values
        .whereType<ManagedOptFormPropModel>()
        .cast<ManagedOptFormPropModel>()
        .toList();
  }

  /// Retrieves a list of all lookup-option property models in the form.
  List<LookupOptFormPropModel> get allLookupOptProps {
    return _allPropModelMapX.values
        .whereType<LookupOptFormPropModel>()
        .cast<LookupOptFormPropModel>()
        .toList();
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Marks root managed-option properties for reload if their criteria has changed.
  void _triggerFilterCriteriaChanged() {
    for (var rootManagedOptProp in _rootManagedOptPropModels) {
      if (rootManagedOptProp.reloadCondition ==
          ManagedOptPropReload.ifCriteriaChanged) {
        rootManagedOptProp._markToReload = true;
      }
    }
  }

  /// Marks root managed-option properties for reload if the item ID has changed.
  void _triggerItemIdChanged() {
    for (var rootManagedOptProp in _rootManagedOptPropModels) {
      if (rootManagedOptProp.reloadCondition ==
          ManagedOptPropReload.ifItemIdChanged) {
        rootManagedOptProp._markToReload = true;
      }
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Sets the internal mode of the form.
  void _setInternalFormMode(InternalFormMode internalFormMode) {
    _internalFormMode = internalFormMode;
    if (internalFormMode != InternalFormMode.creation) {
      _isDuplicatedDraft = false;
    }
  }

  /// Sets the current state of form data.
  void _setFormDataState({
    required FormDataState formDataState,
    required dynamic error,
  }) {
    _formDataState = formDataState;
  }

  /// Sets both the internal form mode and data state simultaneously.
  void _setInternalFormModeAndState({
    required InternalFormMode internalFormMode,
    required FormDataState formDataState,
  }) {
    _internalFormMode = internalFormMode;
    _formDataState = formDataState;
    if (internalFormMode != InternalFormMode.creation) {
      _isDuplicatedDraft = false;
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Sets the manual dirty flag for the form.
  void _setManualDirty(bool manualDirty) {
    __manualDirty = manualDirty;
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Checks whether the form data has been modified (is dirty).
  bool _isDirty() {
    if (__manualDirty) {
      return true;
    }
    for (FormPropModel prop in _allPropModelMapX.values) {
      bool dirty = prop.isDirty();
      if (dirty) {
        return true;
      }
    }
    return false;
  }

  // ***************************************************************************
  // ***************************************************************************

  /// For the first load of an item, updates "Initial Form Data".
  ///
  /// IMPORTANT:
  /// - Other initial [ManagedOptFormPropModel] data will be updated later.
  void _setInitialFormDataForItemFirstLoad() {
    for (FormPropModel prop in _allPropModelMapX.values) {
      prop._initialValue = prop._currentValue;
      prop._initialXData = prop._currentXData;
    }
  }

  /// After save succeeds, updates "Initial Form Data".
  void _updateInitialFormDataAfterSaveSuccess() {
    _isDuplicatedDraft = false;
    __manualDirty = false;
    for (FormPropModel prop in _allPropModelMapX.values) {
      prop._initialValue = prop._currentValue;
      prop._initialXData = prop._currentXData;
    }
  }

  /// Updates current values and extra data from temporary values.
  void _updateTempToReal() {
    for (FormPropModel prop in _allPropModelMapX.values) {
      prop._currentValue = prop._tempCurrentValue;
      prop._currentXData = prop._tempCurrentXData;
    }
  }

  /// Resets all property current values back to their initial values and clears the manual dirty flag.
  void _resetFormData() {
    __manualDirty = false;
    for (FormPropModel prop in _allPropModelMapX.values) {
      prop._currentValue = prop._initialValue;
      prop._currentXData = prop._initialXData;
    }
  }

  /// Clears all form data and resets the state to initial/none conditions.
  void _clearFormDataWithState({required FormDataState formDataState}) {
    _justInitialized = true;
    _formDataState = formDataState;
    _internalFormMode = InternalFormMode.none;
    _isDuplicatedDraft = false;
    __manualDirty = false;
    //
    for (FormPropModel prop in _allPropModelMapX.values) {
      prop._currentValue = null;
      prop._initialValue = null;
      if (prop is ManagedOptFormPropModel) {
        if (prop._markToReload) {
          prop._initialXData = null;
          prop._currentXData = null;
        }
      }
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Sets the current value for a specific property by its name.
  void _setCurrentPropValue({
    required String propName,
    required dynamic value,
  }) {
    FormPropModel? prop = _allPropModelMapX[propName];
    if (prop != null) {
      prop._currentValue = value;
    }
  }

  /// Retrieves the current value of a specific property by its name.
  dynamic _getCurrentPropValue({required String propName}) {
    FormPropModel? prop = _allPropModelMapX[propName];
    if (prop != null) {
      return prop._currentValue;
    }
    return null;
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Returns a map of all property names mapped to their initial values.
  Map<String, dynamic> get _initialFormData {
    return _allPropModelMapX.map((k, v) => MapEntry(k, v._initialValue));
  }

  /// Returns a map of all property names mapped to their current values.
  Map<String, dynamic> get _currentFormData {
    return _allPropModelMapX.map((k, v) => MapEntry(k, v._currentValue));
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Finds and returns an option form property model (managed or lookup) by its name.
  OptFormPropModel? _getOptFormProp(String optPropName) {
    FormPropModel? prop = _allPropModelMapX[optPropName];
    if (prop is OptFormPropModel) {
      return prop;
    }
    return null;
  }

  /// Finds and returns a managed-option form property model by its name.
  ManagedOptFormPropModel? _getManagedOptFormProp(String managedOptPropName) {
    FormPropModel? prop = _allPropModelMapX[managedOptPropName];
    if (prop is ManagedOptFormPropModel) {
      return prop;
    }
    return null;
  }

  /// Finds and returns a lookup-option form property model by its name.
  LookupOptFormPropModel? _getLookupOptFormProp(String lookupOptPropName) {
    FormPropModel? prop = _allPropModelMapX[lookupOptPropName];
    if (prop is LookupOptFormPropModel) {
      return prop;
    }
    return null;
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Finds and returns a plain form property model by its name.
  PlainFormPropModel? _getPlainFormProp(String propName) {
    FormPropModel? prop = _allPropModelMapX[propName];
    if (prop is PlainFormPropModel) {
      return prop;
    }
    return null;
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Checks if a property with the given name is an option form property (managed or lookup).
  bool _isOptFormProp(String propName) {
    return _getOptFormProp(propName) != null;
  }

  /// Checks if a property with the given name is a managed-option form property.
  bool _isManagedOptFormProp(String propName) {
    return _getManagedOptFormProp(propName) != null;
  }

  /// Checks if a property with the given name is a lookup-option form property.
  bool _isLookupOptFormProp(String propName) {
    return _getLookupOptFormProp(propName) != null;
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Sets up temporary states for starting or updating a form activity.
  void _setupTemporaryStateForNewActivity({
    required FormActivityType activityType,
    required Map<String, dynamic> formKeyInstantValues,
  }) {
    __isTempMode = true;
    __addPropsIfNeed(
      propNames: formKeyInstantValues.keys.toList(),
    );
    //
    for (FormPropModel prop in _allPropModelMapX.values) {
      switch (activityType) {
        case FormActivityType.startCreatingOrEditing:
          _formInitialDataReady = false;
          if (prop is PlainFormPropModel || prop is LookupOptFormPropModel) {
            prop._tempCurrentValue = null;
            prop._tempCurrentXData = null;
            prop._tempInitialValue = null;
            prop._tempInitialXData = null;
          } else if (prop is ManagedOptFormPropModel) {
            if (prop._markToReload && prop.parent == null) {
              prop._tempCurrentValue = null;
              prop._tempCurrentXData = null;
              prop._tempInitialValue = null;
              prop._tempInitialXData = null;
            } else {
              prop._tempInitialXData = prop._initialXData;
              prop._tempCurrentXData = prop._currentXData;
              if (_internalFormMode == InternalFormMode.edit) {
                prop._tempInitialValue = prop._initialValue;
                prop._tempCurrentValue = prop._currentValue;
              } else {
                prop._tempInitialValue = null;
                prop._tempCurrentValue = null;
              }
            }
          } else {
            // Never throw.
            throw UnimplementedError("_setupTemporaryStateForNewActivity");
          }
        case FormActivityType.updateFromFormView:
          prop._tempCurrentValue = prop._currentValue;
          prop._tempCurrentXData = prop._currentXData;
          prop._tempInitialValue = prop._initialValue;
          prop._tempInitialXData = prop._initialXData;
          //
          if (formKeyInstantValues.containsKey(prop.propName)) {
            if (prop is PlainFormPropModel) {
              prop._tempCurrentValue = formKeyInstantValues[prop.propName];
            }
          }
        case FormActivityType.patchFormFields:
          prop._tempCurrentValue = prop._currentValue;
          prop._tempCurrentXData = prop._currentXData;
          prop._tempInitialValue = prop._initialValue;
          prop._tempInitialXData = prop._initialXData;
      }
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Retrieves the temporary current value of a property by its name.
  dynamic _getTempCurrentPropValue({required String propName}) {
    FormPropModel? prop = _allPropModelMapX[propName];
    return prop?._tempCurrentValue;
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Retrieves the temporary initial value of a property by its name.
  dynamic _getTempInitialPropValue({required String propName}) {
    FormPropModel? prop = _allPropModelMapX[propName];
    return prop?._tempInitialValue;
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Retrieves the initial value of a property by its name.
  dynamic _getInitialPropValue({required String propName}) {
    FormPropModel? prop = _allPropModelMapX[propName];
    return prop?._initialValue;
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Retrieves the temporary extra data (`XData`) of a managed-option property.
  XData? _getTempManagedOptPropXData({required String propName}) {
    FormPropModel? prop = _allPropModelMapX[propName];
    if (prop is ManagedOptFormPropModel) {
      return prop._tempCurrentXData;
    }
    return null;
  }

  /// Retrieves the current extra data (`XData`) of a managed-option property.
  XData? _getCurrentManagedOptPropXData({required String propName}) {
    FormPropModel? prop = _allPropModelMapX[propName];
    if (prop is ManagedOptFormPropModel) {
      return prop._currentXData;
    }
    return null;
  }

  /// Retrieves the raw data inside the extra data (`XData`) of a managed-option property.
  dynamic _getCurrentManagedOptPropData({required String propName}) {
    XData? managedOptPropXData =
        _getCurrentManagedOptPropXData(propName: propName);
    return managedOptPropXData?.data;
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Finds and returns an option form property model by its name.
  OptFormPropModel? _findOptFormProp(String optPropName) {
    FormPropModel? prop = _allPropModelMapX[optPropName];
    if (prop is OptFormPropModel) {
      return prop;
    }
    return null;
  }

  /// Finds and returns a managed-option form property model by its name.
  ManagedOptFormPropModel? _findManagedOptFormProp(String managedOptPropName) {
    FormPropModel? prop = _allPropModelMapX[managedOptPropName];
    if (prop is ManagedOptFormPropModel) {
      return prop;
    }
    return null;
  }

  /// Finds and returns a lookup-option form property model by its name.
  LookupOptFormPropModel? _findLookupOptFormProp(String lookupOptPropName) {
    FormPropModel? prop = _allPropModelMapX[lookupOptPropName];
    if (prop is LookupOptFormPropModel) {
      return prop;
    }
    return null;
  }

  /// Debug helper to get the load count of a managed-option property.
  int _debugGetManagedOptPropLoadCount({
    required String managedOptPropName,
  }) {
    ManagedOptFormPropModel? prop = _findManagedOptFormProp(managedOptPropName);
    return prop?._loadCount ?? 0;
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Recursively updates children option values to null.
  void _updateChildrenOptValueToNullCascade({
    required OptFormPropModel optProp,
  }) {
    for (OptFormPropModel child in optProp._children) {
      child._tempCurrentValue = null;
      child._tempCurrentXData = null;
      //
      _updateChildrenOptValueToNullCascade(optProp: child);
    }
  }

  /// Recursively updates children managed-option values to null.
  void _updateChildrenManagedOptValueToNullCascade({
    required ManagedOptFormPropModel managedOptProp,
  }) {
    _updateChildrenOptValueToNullCascade(optProp: managedOptProp);
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Updates temporary values for properties based on provided value maps.
  void _updatePropsTempValues(Map<String, dynamic> propValues) {
    __addPropsIfNeed(
      propNames: propValues.keys.toList(),
    );
    //
    final candidateUpdateValues = {...propValues};
    //
    // IMPORTANT:
    // Update data for FormModelStructure from ROOTs to LEAVES,
    // and reset child option values to null if the parent value is null or unselected.
    //
    for (FormPropModel prop in _allPropModelMapX.values) {
      prop._candidateUpdateValue = null;
      prop._valueUpdated = false;
      prop._markTempDirty = false;
    }
    //
    for (String propName in candidateUpdateValues.keys) {
      FormPropModel? prop = _allPropModelMapX[propName];
      if (prop != null) {
        prop._markTempDirty = true;
      }
    }
    //
    for (OptFormPropModel rootProp in _rootOptPropModels) {
      rootProp._updateTempValueCascade(
        updateValues: candidateUpdateValues,
      );
    }
    for (PlainFormPropModel commonItem in _plainPropModels) {
      commonItem._updateTempValue(
        updateValues: candidateUpdateValues,
      );
    }
    // Apply to all _markTempDirty Prop:
    for (FormPropModel prop in _allPropModelMapX.values) {
      if (prop._markTempDirty) {
        prop._tempCurrentValue = prop._candidateUpdateValue;
      }
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Checks if any properties are missing and adds them dynamically if needed.
  void __addPropsIfNeed({required List<String> propNames}) {
    for (String propName in propNames) {
      FormPropModel? prop = _allPropModelMapX[propName];
      if (prop == null) {
        print("""\n
            ****************************************************************************************************
            *** WARNING ***: You should declare prop '$propName' explicitly in ${getClassName(formModel)}.
            ****************************************************************************************************
            """);
        //
        __createAndAddNewPlainProp(
          propName: propName,
          markTempDirty: false,
        );
      }
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Creates and adds a new plain property model dynamically.
  void __createAndAddNewPlainProp({
    required String propName,
    required bool markTempDirty,
  }) {
    if (_allPropModelMapX.containsKey(propName)) {
      return;
    }
    PlainFormPropModel newPlainProp = PlainFormPropModel(
      propName: propName,
    );
    __initPlainProp(
      newPlainProp: newPlainProp,
      markTempDirty: markTempDirty,
    );
  }

  /// Initializes and registers a new plain property model.
  void __initPlainProp({
    required PlainFormPropModel newPlainProp,
    required bool markTempDirty,
  }) {
    newPlainProp._structure = this;
    newPlainProp._markTempDirty = markTempDirty;
    _allPropModelMapX[newPlainProp.propName] = newPlainProp;
    _allPropModelByPatchNameMap[newPlainProp.patchPropName] = newPlainProp;
    _plainPropModels.add(newPlainProp);
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Initializes and registers a new calculated property model.
  void __initCalculatedProp({
    required CalculatedFormPropModel newCalculatedProp,
    required bool markTempDirty,
  }) {
    newCalculatedProp._structure = this;
    newCalculatedProp._markTempDirty = markTempDirty;
    _allPropModelMapX[newCalculatedProp.propName] = newCalculatedProp;
    _allPropModelByPatchNameMap[newCalculatedProp.patchPropName] =
        newCalculatedProp;
    _calculatedPropModels.add(newCalculatedProp);
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Sets temporary extra data (`XData`) for a managed-option property.
  void _setTempManagedOptPropXData({
    required String managedOptPropName,
    required XData? managedOptPropXData,
  }) {
    FormPropModel? prop = _allPropModelMapX[managedOptPropName];
    if (prop == null) {
      throw AppError(errorMessage: 'No Prop "$managedOptPropName"');
    }
    if (prop is ManagedOptFormPropModel) {
      prop._tempCurrentXData = managedOptPropXData;
    } else {
      throw AppError(
        errorMessage:
            'Invalid Prop "$managedOptPropName", it must be $ManagedOptFormPropModel',
      );
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Sets temporary value and optionally initial value for a plain property.
  void _setTempPlainPropValue({
    required String propName,
    required Object? value,
    required bool setForInitial,
  }) {
    FormPropModel? prop = _allPropModelMapX[propName];
    if (prop == null) {
      throw AppError(
        errorMessage: 'No propName "$propName"',
        errorDetails: null,
      );
    } else if (prop is! PlainFormPropModel) {
      throw AppError(
        errorMessage: '"$propName" is not $PlainFormPropModel',
        errorDetails: null,
      );
    }
    prop._tempCurrentValue = value;
    if (setForInitial) {
      prop._tempInitialValue = value;
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Debug getter for root option property models (managed + lookup).
  @DebugMethodAnnotation()
  List<OptFormPropModel> get debugRootOptProps => _rootOptPropModels;

  /// Debug getter for root managed-option property models.
  @DebugMethodAnnotation()
  List<ManagedOptFormPropModel> get debugRootManagedOptProps =>
      _rootManagedOptPropModels;

  /// Debug getter for root lookup-option property models.
  @DebugMethodAnnotation()
  List<LookupOptFormPropModel> get debugRootLookupOptProps =>
      _rootLookupOptPropModels;

  /// Debug getter for plain property models.
  @DebugMethodAnnotation()
  List<PlainFormPropModel> get plainProps => _plainPropModels;

  // ***************************************************************************
  // ***************************************************************************

  /// Prints temporary debugging information for the form structure.
  void _printTemporaryInfo(String prefix) {
    print("\n\n--------------------------------------------------------------");
    print(" ---> $prefix");
    for (OptFormPropModel rootItem in _rootOptPropModels) {
      rootItem._printTempInfoCascade(indentFactor: 1);
    }
    print("--------------------------------------------------------------");
  }
}
