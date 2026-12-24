part of '../../../core.dart';

/// Base class for all form property definitions:
/// - [PlainFormPropDef]: Standalone scalar/value properties without dynamic options.
/// - [OptFormPropDef]: Option-backed properties supporting parent-child cascades,
///   subdivided into [ManagedOptFormPropDef] and [LookupOptFormPropDef].
abstract class FormPropDef<V> {
  final String propName;
  final String? patchPropName;
  final String? description;

  /// Whether this property's value is preserved when duplicating the current item.
  /// Set to `false` for primary keys (`id`), server-generated timestamps
  /// (`createdAt`), or attached files (`xFiles`).
  final bool copyOnDuplicate;

  Type get dataType => V;

  /// Effective key used to look up this property in [FormPatch.toPatchData].
  /// Defaults to [propName] when [patchPropName] is not specified.
  String get effectivePatchPropName => patchPropName ?? propName;

  FormPropDef._({
    required this.propName,
    this.patchPropName,
    required this.description,
    this.copyOnDuplicate = true,
  }) {
    // Validate property name syntax:
    FormPropNameObj.parse(propName: propName);
    if (patchPropName != null) {
      FormPropNameObj.parse(propName: patchPropName!);
    }
  }
}

// *****************************************************************************

/// Value-only standalone property definition (no option dataset, no cascade).
class PlainFormPropDef<V> extends FormPropDef<V> {
  PlainFormPropDef({
    required super.propName,
    super.patchPropName,
    super.description,
    super.copyOnDuplicate,
  }) : super._();

  PlainFormPropModel<V> createModel({
    required String propName,
  }) {
    return PlainFormPropModel<V>(
      propName: propName,
      patchPropName: effectivePatchPropName,
    );
  }
}

// *****************************************************************************

/// Base definition for option-backed properties that can form parent-child
/// cascade hierarchies.
abstract class OptFormPropDef<V> extends FormPropDef<V> {
  late final OptFormPropDef? parent;

  final OptSelectionMode selectionMode;

  final List<OptFormPropDef> _children;

  List<OptFormPropDef> get children => List.unmodifiable(_children);

  OptFormPropDef._({
    required super.propName,
    super.patchPropName,
    super.copyOnDuplicate,
    required super.description,
    required List<OptFormPropDef> children,
    required this.selectionMode,
  })  : _children = [...children],
        super._();

  OptFormPropModel<V> createModel({
    required OptFormPropModel? parent,
    required String propName,
  });
}

// *****************************************************************************

/// Option property definition backed by form-managed [XData] (e.g., dropdowns).
class ManagedOptFormPropDef<V> extends OptFormPropDef<V> {
  final ManagedOptPropReload reloadCondition;

  ManagedOptFormPropDef._({
    required super.propName,
    super.patchPropName,
    super.copyOnDuplicate,
    required super.description,
    required super.children,
    required super.selectionMode,
    required this.reloadCondition,
  }) : super._();

  factory ManagedOptFormPropDef.singleSelection({
    required String propName,
    String? patchPropName,
    String? description,
    List<OptFormPropDef> children = const [],
    ManagedOptPropReload reloadCondition =
        ManagedOptPropReload.ifCriteriaChanged,
    String? nextPropName,
  }) {
    return ManagedOptFormPropDef._(
      propName: propName,
      patchPropName: patchPropName,
      description: description,
      children: children,
      selectionMode: OptSelectionMode.single,
      reloadCondition: reloadCondition,
    );
  }

  factory ManagedOptFormPropDef.multiSelection({
    required String propName,
    String? patchPropName,
    String? description,
    List<OptFormPropDef> children = const [],
    ManagedOptPropReload reloadCondition =
        ManagedOptPropReload.ifCriteriaChanged,
    String? nextPropName,
  }) {
    return ManagedOptFormPropDef._(
      propName: propName,
      patchPropName: patchPropName,
      description: description,
      children: children,
      selectionMode: OptSelectionMode.multi,
      reloadCondition: reloadCondition,
    );
  }

  @override
  ManagedOptFormPropModel<V> createModel({
    required OptFormPropModel? parent,
    required String propName,
  }) {
    return selectionMode == OptSelectionMode.single
        ? ManagedOptSsFormPropModel<V>(
            propName: propName,
            patchPropName: effectivePatchPropName,
            parent: parent,
            reloadCondition: reloadCondition,
          )
        : ManagedOptMsFormPropModel<V>(
            propName: propName,
            patchPropName: effectivePatchPropName,
            parent: parent,
            reloadCondition: reloadCondition,
          );
  }
}

// *****************************************************************************

/// Option property definition backed by external lookup (e.g., LOV or Autocomplete).
/// Does not load [XData] inside [FormModel]; uses virtual ID comparison for cascade.
class LookupOptFormPropDef<V> extends OptFormPropDef<V> {
  LookupOptFormPropDef._({
    required super.propName,
    super.patchPropName,
    super.copyOnDuplicate,
    required super.description,
    required super.children,
    required super.selectionMode,
  }) : super._();

  factory LookupOptFormPropDef.singleSelection({
    required String propName,
    String? patchPropName,
    String? description,
    List<OptFormPropDef> children = const [],
    String? nextPropName,
  }) {
    return LookupOptFormPropDef._(
      propName: propName,
      patchPropName: patchPropName,
      description: description,
      children: children,
      selectionMode: OptSelectionMode.single,
    );
  }

  factory LookupOptFormPropDef.multiSelection({
    required String propName,
    String? patchPropName,
    String? description,
    List<OptFormPropDef> children = const [],
    String? nextPropName,
  }) {
    return LookupOptFormPropDef._(
      propName: propName,
      patchPropName: patchPropName,
      description: description,
      children: children,
      selectionMode: OptSelectionMode.multi,
    );
  }

  @override
  LookupOptFormPropModel<V> createModel({
    required OptFormPropModel? parent,
    required String propName,
  }) {
    return selectionMode == OptSelectionMode.single
        ? LookupOptSsFormPropModel<V>(
            propName: propName,
            patchPropName: effectivePatchPropName,
            parent: parent,
          )
        : LookupOptMsFormPropModel<V>(
            propName: propName,
            patchPropName: effectivePatchPropName,
            parent: parent,
          );
  }
}

// *****************************************************************************

/// Computed form property definition whose value is derived dynamically.
class CalculatedPropDef<V> extends FormPropDef<V> {
  final V Function() calculate;

  CalculatedPropDef({
    required super.propName,
    super.patchPropName,
    super.copyOnDuplicate,
    required this.calculate,
    super.description,
  }) : super._();

  CalculatedFormPropModel<V> createModel({
    required String propName,
  }) {
    return CalculatedFormPropModel<V>(
      propName: propName,
      patchPropName: effectivePatchPropName,
      calculate: () {
        throw UnimplementedError("CalculatedPropDef");
      },
    );
  }
}
