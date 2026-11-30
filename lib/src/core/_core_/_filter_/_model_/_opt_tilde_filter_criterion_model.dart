part of '../../core.dart';

/// Base model for option-backed tilde filter criteria (both managed [XData]
/// and external lookup) supporting parent-child cascade hierarchies.
abstract class OptTildeFilterCriterionModel<V>
    extends TildeFilterCriterionModel<V> {
  final OptTildeFilterCriterionModel? parent;

  final OptSelectionMode selectionMode;
  final List<OptTildeFilterCriterionModel> _children;

  List<OptTildeFilterCriterionModel> get children =>
      List.unmodifiable(_children);

  final DefaultSettingPolicy defaultSettingPolicy;
  final String? parentMatchSuffix;

  bool get isRoot => parent == null;

  OptTildeFilterCriterionModel({
    required this.parent,
    required super.tildeCriterionName,
    super.patchTildeCriterionName,
    required super.criterionName,
    required super.tildeSuffix,
    required this.defaultSettingPolicy,
    required this.parentMatchSuffix,
    required List<OptTildeFilterCriterionModel> children,
    required this.selectionMode,
  }) : _children = [...children];

  void _updateTempValueCascade({
    required Map<String, dynamic> updateValues,
  });

  void _printTempInfoCascade({required int indentFactor}) {
    print(
        "${("- - - " *
            indentFactor)} $tildeCriterionName >>> UpdateVal: $_candidateUpdateValue >>> tempCurrentXData: $_tempCurrentXData");
    for (var child in children) {
      child._printTempInfoCascade(indentFactor: indentFactor + 1);
    }
  }
}
