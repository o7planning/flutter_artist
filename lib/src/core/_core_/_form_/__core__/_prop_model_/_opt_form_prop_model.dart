part of '../../../core.dart';

/// Base property model for option-backed properties (both form-managed [XData]
/// and external lookup) supporting parent-child cascade hierarchies.
abstract class OptFormPropModel<V> extends FormPropModel<V> {
  final OptFormPropModel? parent;

  /// Selection mode (single or multi) for this option property.
  final OptSelectionMode selectionMode;

  final List<OptFormPropModel> _children = [];

  bool get isRoot => parent == null;

  List<OptFormPropModel> get children => List.unmodifiable(_children);

  OptFormPropModel({
    required this.parent,
    required super.propName,
    super.patchPropName,
    required this.selectionMode,
  });

  void _updateTempValueCascade({
    required Map<String, dynamic> updateValues,
  });

  void _printTempInfoCascade({required int indentFactor}) {
    print(
        "${("- - - " *
            indentFactor)} $propName >>> UpdateVal: $_candidateUpdateValue >>> tempCurrentXData: $_tempCurrentXData");
    for (var child in _children) {
      child._printTempInfoCascade(indentFactor: indentFactor + 1);
    }
  }
}
