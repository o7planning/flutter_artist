part of '../../../core.dart';

/// Base class for all form property definitions:
/// - [PlainFormPropDef]: Standalone scalar/value properties without dynamic options.
/// - [OptFormPropDef]: Option-backed properties supporting parent-child cascades,
///   subdivided into [ManagedOptFormPropDef] and [LookupOptFormPropDef].
abstract class FormPropDef<V> {
  final String propName;
  final String? description;

  Type get dataType => V;

  FormPropDef._({
    required this.propName,
    required this.description,
  }) {
    // Check the validity of the name:
    FormPropNameObj.parse(propName: propName);
  }
}

// *****************************************************************************

/// Value-only standalone property definition (no option dataset, no cascade).
class PlainFormPropDef<V> extends FormPropDef<V> {
  PlainFormPropDef({
    required super.propName,
    super.description,
  }) : super._();

  PlainFormPropModel<V> createModel({
    required String propName,
  }) {
    return PlainFormPropModel<V>(
      propName: propName,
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
    required super.description,
    required super.children,
    required super.selectionMode,
    required this.reloadCondition,
  }) : super._();

  factory ManagedOptFormPropDef.singleSelection({
    required String propName,
    String? description,
    List<OptFormPropDef> children = const [],
    ManagedOptPropReload reloadCondition =
        ManagedOptPropReload.ifCriteriaChanged,
    String? nextPropName,
  }) {
    return ManagedOptFormPropDef._(
      propName: propName,
      description: description,
      children: children,
      selectionMode: OptSelectionMode.single,
      reloadCondition: reloadCondition,
    );
  }

  factory ManagedOptFormPropDef.multiSelection({
    required String propName,
    String? description,
    List<OptFormPropDef> children = const [],
    ManagedOptPropReload reloadCondition =
        ManagedOptPropReload.ifCriteriaChanged,
    String? nextPropName,
  }) {
    return ManagedOptFormPropDef._(
      propName: propName,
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
            parent: parent,
            reloadCondition: reloadCondition,
          )
        : ManagedOptMsFormPropModel<V>(
            propName: propName,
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
    required super.description,
    required super.children,
    required super.selectionMode,
  }) : super._();

  factory LookupOptFormPropDef.singleSelection({
    required String propName,
    String? description,
    List<OptFormPropDef> children = const [],
    String? nextPropName,
  }) {
    return LookupOptFormPropDef._(
      propName: propName,
      description: description,
      children: children,
      selectionMode: OptSelectionMode.single,
    );
  }

  factory LookupOptFormPropDef.multiSelection({
    required String propName,
    String? description,
    List<OptFormPropDef> children = const [],
    String? nextPropName,
  }) {
    return LookupOptFormPropDef._(
      propName: propName,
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
            parent: parent,
          )
        : LookupOptMsFormPropModel<V>(
            propName: propName,
            parent: parent,
          );
  }
}

// *****************************************************************************

class CalculatedPropDef<V> extends FormPropDef<V> {
  final V Function() calculate;

  CalculatedPropDef({
    required super.propName,
    required this.calculate,
    super.description,
  }) : super._();

  CalculatedFormPropModel<V> createModel({
    required String propName,
  }) {
    return CalculatedFormPropModel<V>(
      propName: propName,
      calculate: () {
        throw UnimplementedError("CalculatedPropDef");
      },
    );
  }
}
