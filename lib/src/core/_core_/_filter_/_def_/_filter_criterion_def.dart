part of '../../core.dart';

/// Base class for all filter criterion definitions:
/// - [PlainFilterCriterionDef]: Standalone scalar, multi-value, or range criteria without dynamic options.
/// - [OptFilterCriterionDef]: Option-backed criteria supporting parent-child cascades,
///   subdivided into [ManagedOptFilterCriterionDef] and [LookupOptFilterCriterionDef].
abstract class FilterCriterionDef<V extends Object> {
  final Set<String> _tildeSuffixes = {};

  final String criterionBaseName;
  final String? patchTildeCriterionName;
  final String fieldName;
  final String? description;
  final SimpleValConverter<V>? __toFieldValue;
  final SimpleRangeValConverter<V>? __toRangeFieldValue;

  bool get toFieldValueProvided =>
      __toFieldValue != null || __toRangeFieldValue != null;

  Type get dataType => V;

  bool get isSimpleDataType => SimpleVal.isSimpleDataType(V);

  FilterCriterionDef._({
    required this.criterionBaseName,
    this.patchTildeCriterionName,
    required this.description,
    required String? fieldName,
    required SimpleValConverter<V>? toFieldValue,
    SimpleRangeValConverter<V>? toRangeFieldValue,
  })  : fieldName = fieldName ?? criterionBaseName,
        __toFieldValue = toFieldValue,
        __toRangeFieldValue = toRangeFieldValue {
    // Validate criterion base name syntax:
    FilterCriterionNameObj.parse(criterionBaseName: criterionBaseName);
    if (fieldName != null) {
      FilterFieldNameObj.parse(fieldName: fieldName);
    }
    if (patchTildeCriterionName != null &&
        !NameUtils.isValidTildeFilterCriterionName(patchTildeCriterionName!) &&
        !NameUtils.isValidFilterCriterionName(patchTildeCriterionName!)) {
      throw TildeFilterCriterionNameInvalidError(
        tildeCriterionName: patchTildeCriterionName!,
      );
    }
    if (__toRangeFieldValue == null &&
        !SimpleVal.isSimpleDataType(V) &&
        toFieldValue == null) {
      throw FilterCriterionNoFieldValueConverterError(
        criterionBaseName: criterionBaseName,
        dataType: dataType,
      );
    }
  }

  Object? _convert(V? baseValue) {
    if (__toRangeFieldValue != null) {
      if (baseValue == null) {
        return null;
      }
      final SimpleRangeVal? rangeVal = __toRangeFieldValue.call(baseValue);
      if (rangeVal == null || rangeVal.isBothNull) {
        return null;
      }
      if (rangeVal.isPartiallyNull) {
        throw FilterConditionInvalidRangeValueError(
          criterionName: criterionBaseName,
          fieldName: fieldName,
        );
      }
      return rangeVal.toList();
    }

    if (__toFieldValue == null) {
      final isSimple = SimpleVal.isSimpleValue(baseValue);
      if (isSimple) {
        return baseValue;
      }
      // Never run.
      throw AppError(
        errorMessage: "The '$dataType' is not simple data type, "
            "you need to provide the toFieldValue() function to convert it to a simple data type.",
      );
    }
    if (baseValue == null) {
      return null;
    }
    if (baseValue is List) {
      return baseValue.map((e) => __toFieldValue.call(e).value).toList();
    }
    return __toFieldValue.call(baseValue).value;
  }

  void _printDebugTildeSuffixes() {
    print("@@ criterionName: $criterionBaseName --> $_tildeSuffixes");
  }

  void _printDebugTildeSuffixesCascade() {
    _printDebugTildeSuffixes();
    if (this is OptFilterCriterionDef) {
      final OptFilterCriterionDef optSelf = this as OptFilterCriterionDef;
      for (FilterCriterionDef childDef in optSelf._children) {
        childDef._printDebugTildeSuffixesCascade();
      }
    }
  }
}

// *****************************************************************************

/// Value-only standalone filter criterion definition (no option dataset, no cascade).
class PlainFilterCriterionDef<V extends Object> extends FilterCriterionDef<V> {
  final PlainCriterionValueKind valueKind;

  bool get isMulti => valueKind == PlainCriterionValueKind.multi;

  bool get isRange => valueKind == PlainCriterionValueKind.range;

  /// Declares a single-value plain filter criterion holding `V?`.
  PlainFilterCriterionDef({
    required super.criterionBaseName,
    super.patchTildeCriterionName,
    super.fieldName,
    super.toFieldValue,
    super.description,
  })  : valueKind = PlainCriterionValueKind.single,
        super._();

  /// Declares a multi-value plain filter criterion holding `List<V>?`
  /// (for collection widgets such as filter chips or tag inputs paired with `in`/`notIn`).
  PlainFilterCriterionDef.multi({
    required super.criterionBaseName,
    super.patchTildeCriterionName,
    super.fieldName,
    super.toFieldValue,
    super.description,
  })  : valueKind = PlainCriterionValueKind.multi,
        super._();

  /// Declares a two-endpoint range plain filter criterion holding `V?`
  /// (such as `DateTimeRange` or `RangeValues`) paired with `between`/`notBetween`.
  PlainFilterCriterionDef.range({
    required super.criterionBaseName,
    super.patchTildeCriterionName,
    super.fieldName,
    required SimpleRangeValConverter<V> toRangeFieldValue,
    super.description,
  })  : valueKind = PlainCriterionValueKind.range,
        super._(
          toFieldValue: null,
          toRangeFieldValue: toRangeFieldValue,
        );

  PlainTildeFilterCriterionModel<V> createTildeCriterionModel({
    required String tildeCriterionName,
    required String criterionName,
    required String tildeSuffix,
  }) {
    final String effectivePatchName =
        patchTildeCriterionName ?? tildeCriterionName;
    if (isMulti) {
      return PlainMvTildeFilterCriterionModel<V>(
        tildeCriterionName: tildeCriterionName,
        patchTildeCriterionName: effectivePatchName,
        criterionName: criterionName,
        tildeSuffix: tildeSuffix,
      );
    }
    return PlainSvTildeFilterCriterionModel<V>(
      tildeCriterionName: tildeCriterionName,
      patchTildeCriterionName: effectivePatchName,
      criterionName: criterionName,
      tildeSuffix: tildeSuffix,
    );
  }
}

// *****************************************************************************

/// Base definition for option-backed filter criteria that can participate in
/// parent-child cascade hierarchies.
abstract class OptFilterCriterionDef<V extends Object>
    extends FilterCriterionDef<V> {
  late final OptFilterCriterionDef? parent;

  final OptSelectionMode selectionMode;

  final List<TildeCriterionConfig> tildeCriterionConfigs;

  // String tildeSuffix -> TildeCriterionConfig.
  final Map<String, TildeCriterionConfig> __tildeCriterionConfigMap = {};

  final List<OptFilterCriterionDef> _children;

  List<OptFilterCriterionDef> get children => List.unmodifiable(_children);

  TildeCriterionConfig findOrCreateTildeCriterionConfig({
    required String tildeSuffix,
  }) {
    TildeCriterionConfig? def = __tildeCriterionConfigMap[tildeSuffix];
    if (def == null) {
      def = TildeCriterionConfig(suffix: tildeSuffix);
      __tildeCriterionConfigMap[tildeSuffix] = def;
    }
    return def;
  }

  OptFilterCriterionDef._({
    required super.criterionBaseName,
    super.patchTildeCriterionName,
    required super.fieldName,
    required super.toFieldValue,
    required super.description,
    required this.tildeCriterionConfigs,
    required List<OptFilterCriterionDef> children,
    required this.selectionMode,
  })  : _children = [...children],
        super._() {
    for (TildeCriterionConfig config in tildeCriterionConfigs) {
      bool value1 = NameUtils.isValidTildeSuffix(config.suffix);
      if (!value1) {
        throw TildeCriterionConfigInvalidSuffixError(
          tildeSuffix: config.suffix,
          criterionBaseName: criterionBaseName,
        );
      }
      bool value2 = NameUtils.isValidTildeSuffix(config.parentMatchSuffix);
      if (!value2) {
        throw TildeCriterionConfigInvalidSuffixError(
          tildeSuffix: config.parentMatchSuffix,
          criterionBaseName: criterionBaseName,
        );
      }
      if (__tildeCriterionConfigMap.containsKey(config.suffix)) {
        throw TildeCriterionConfigDuplicationSuffixError(
          tildeSuffix: config.suffix,
          criterionBaseName: criterionBaseName,
        );
      }
      __tildeCriterionConfigMap[config.suffix] = config;
    }
  }

  OptTildeFilterCriterionModel<V> createTildeCriterionModel({
    required OptTildeFilterCriterionModel? parent,
    required String tildeCriterionName,
    required String? patchTildeCriterionName,
    required String criterionName,
    required String tildeSuffix,
    required DefaultSettingPolicy defaultSettingPolicy,
    required String parentMatchSuffix,
  });

  void printDebugSuffixes() {
    print("criterionBaseName: $criterionBaseName --> $_tildeSuffixes");
  }
}

// *****************************************************************************

/// Option filter criterion definition backed by filter-managed [XData] (e.g., dropdowns).
class ManagedOptFilterCriterionDef<V extends Object>
    extends OptFilterCriterionDef<V> {
  ManagedOptFilterCriterionDef._({
    required super.criterionBaseName,
    super.patchTildeCriterionName,
    required super.fieldName,
    required super.toFieldValue,
    required super.description,
    required super.tildeCriterionConfigs,
    required super.children,
    required super.selectionMode,
  }) : super._();

  factory ManagedOptFilterCriterionDef.singleSelection({
    required String criterionBaseName,
    String? patchTildeCriterionName,
    String? description,
    required String? fieldName,
    required SimpleValConverter<V>? toFieldValue,
    List<TildeCriterionConfig> tildeCriterionConfigs = const [],
    List<OptFilterCriterionDef> children = const [],
  }) {
    return ManagedOptFilterCriterionDef._(
      criterionBaseName: criterionBaseName,
      patchTildeCriterionName: patchTildeCriterionName,
      fieldName: fieldName,
      toFieldValue: toFieldValue,
      description: description,
      tildeCriterionConfigs: tildeCriterionConfigs,
      children: children,
      selectionMode: OptSelectionMode.single,
    );
  }

  factory ManagedOptFilterCriterionDef.multiSelection({
    required String criterionBaseName,
    String? patchTildeCriterionName,
    String? description,
    required String? fieldName,
    required SimpleValConverter<V>? toFieldValue,
    List<TildeCriterionConfig> tildeCriterionConfigs = const [],
    List<OptFilterCriterionDef> children = const [],
  }) {
    return ManagedOptFilterCriterionDef._(
      criterionBaseName: criterionBaseName,
      patchTildeCriterionName: patchTildeCriterionName,
      fieldName: fieldName,
      toFieldValue: toFieldValue,
      description: description,
      children: children,
      selectionMode: OptSelectionMode.multi,
      tildeCriterionConfigs: tildeCriterionConfigs,
    );
  }

  @override
  ManagedOptTildeFilterCriterionModel<V> createTildeCriterionModel({
    required OptTildeFilterCriterionModel? parent,
    required String tildeCriterionName,
    required String? patchTildeCriterionName,
    required String criterionName,
    required String tildeSuffix,
    required DefaultSettingPolicy defaultSettingPolicy,
    required String parentMatchSuffix,
  }) {
    final String effectivePatchName = patchTildeCriterionName ??
        this.patchTildeCriterionName ??
        tildeCriterionName;
    return selectionMode == OptSelectionMode.single
        ? ManagedOptSsTildeFilterCriterionModel<V>(
            tildeCriterionName: tildeCriterionName,
            patchTildeCriterionName: effectivePatchName,
            criterionName: criterionName,
            tildeSuffix: tildeSuffix,
            defaultSettingPolicy: defaultSettingPolicy,
            parentMatchSuffix: parentMatchSuffix,
            parent: parent,
          )
        : ManagedOptMsTildeFilterCriterionModel<V>(
            tildeCriterionName: tildeCriterionName,
            patchTildeCriterionName: effectivePatchName,
            criterionName: criterionName,
            tildeSuffix: tildeSuffix,
            defaultSettingPolicy: defaultSettingPolicy,
            parentMatchSuffix: parentMatchSuffix,
            parent: parent,
          );
  }
}

// *****************************************************************************

/// Option filter criterion definition backed by external lookup (e.g., LOV or Autocomplete).
/// Does not load [XData] inside [FilterModel]; uses virtual ID comparison for cascade.
class LookupOptFilterCriterionDef<V extends Object>
    extends OptFilterCriterionDef<V> {
  LookupOptFilterCriterionDef._({
    required super.criterionBaseName,
    super.patchTildeCriterionName,
    required super.fieldName,
    required super.toFieldValue,
    required super.description,
    required super.tildeCriterionConfigs,
    required super.children,
    required super.selectionMode,
  }) : super._();

  factory LookupOptFilterCriterionDef.singleSelection({
    required String criterionBaseName,
    String? patchTildeCriterionName,
    String? description,
    required String? fieldName,
    required SimpleValConverter<V>? toFieldValue,
    List<TildeCriterionConfig> tildeCriterionConfigs = const [],
    List<OptFilterCriterionDef> children = const [],
  }) {
    return LookupOptFilterCriterionDef._(
      criterionBaseName: criterionBaseName,
      patchTildeCriterionName: patchTildeCriterionName,
      fieldName: fieldName,
      toFieldValue: toFieldValue,
      description: description,
      tildeCriterionConfigs: tildeCriterionConfigs,
      children: children,
      selectionMode: OptSelectionMode.single,
    );
  }

  factory LookupOptFilterCriterionDef.multiSelection({
    required String criterionBaseName,
    String? patchTildeCriterionName,
    String? description,
    required String? fieldName,
    required SimpleValConverter<V>? toFieldValue,
    List<TildeCriterionConfig> tildeCriterionConfigs = const [],
    List<OptFilterCriterionDef> children = const [],
  }) {
    return LookupOptFilterCriterionDef._(
      criterionBaseName: criterionBaseName,
      patchTildeCriterionName: patchTildeCriterionName,
      fieldName: fieldName,
      toFieldValue: toFieldValue,
      description: description,
      tildeCriterionConfigs: tildeCriterionConfigs,
      children: children,
      selectionMode: OptSelectionMode.multi,
    );
  }

  @override
  LookupOptTildeFilterCriterionModel<V> createTildeCriterionModel({
    required OptTildeFilterCriterionModel? parent,
    required String tildeCriterionName,
    required String? patchTildeCriterionName,
    required String criterionName,
    required String tildeSuffix,
    required DefaultSettingPolicy defaultSettingPolicy,
    required String parentMatchSuffix,
  }) {
    final String effectivePatchName = patchTildeCriterionName ??
        this.patchTildeCriterionName ??
        tildeCriterionName;
    return selectionMode == OptSelectionMode.single
        ? LookupOptSsTildeFilterCriterionModel<V>(
            tildeCriterionName: tildeCriterionName,
            patchTildeCriterionName: effectivePatchName,
            criterionName: criterionName,
            tildeSuffix: tildeSuffix,
            defaultSettingPolicy: defaultSettingPolicy,
            parentMatchSuffix: parentMatchSuffix,
            parent: parent,
          )
        : LookupOptMsTildeFilterCriterionModel<V>(
            tildeCriterionName: tildeCriterionName,
            patchTildeCriterionName: effectivePatchName,
            criterionName: criterionName,
            tildeSuffix: tildeSuffix,
            defaultSettingPolicy: defaultSettingPolicy,
            parentMatchSuffix: parentMatchSuffix,
            parent: parent,
          );
  }
}

// *****************************************************************************

/// Computed filter criterion definition whose value is derived dynamically.
class CalculatedCriterionDef<V extends Object> extends FilterCriterionDef<V> {
  final V Function() calculate;

  CalculatedCriterionDef({
    required super.criterionBaseName,
    super.patchTildeCriterionName,
    required this.calculate,
    required super.fieldName,
    required super.toFieldValue,
    super.description,
  }) : super._();

  CalculatedTildeFilterCriterionModel<V> createModel({
    required String tildeCriterionName,
    required String criterionName,
    required String tildeSuffix,
  }) {
    return CalculatedTildeFilterCriterionModel<V>(
      tildeCriterionName: tildeCriterionName,
      patchTildeCriterionName: patchTildeCriterionName ?? tildeCriterionName,
      criterionName: criterionName,
      tildeSuffix: tildeSuffix,
      calculate: () {
        throw UnimplementedError("CalculatedTildeFilterCriterionModel");
      },
    );
  }
}
