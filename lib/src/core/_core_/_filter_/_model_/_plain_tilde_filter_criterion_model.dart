part of '../../core.dart';


/// Base runtime model for standalone plain tilde filter criteria
/// (subdivided into [PlainSvTildeFilterCriterionModel] and
/// [PlainMvTildeFilterCriterionModel]).
abstract class PlainTildeFilterCriterionModel<V>
    extends TildeFilterCriterionModel<V> {
  final bool isMulti;

  PlainTildeFilterCriterionModel._({
    required super.tildeCriterionName,
    super.patchTildeCriterionName,
    required super.criterionName,
    required super.tildeSuffix,
    required this.isMulti,
  });

  void _updateTempValue({
    required Map<String, dynamic> updateValues,
  }) {
    if (!_valueUpdated && _markTempDirty) {
      final dynamic newValue = updateValues[tildeCriterionName];
      _candidateUpdateValue = newValue;
      _valueUpdated = true;
    }
  }
}
