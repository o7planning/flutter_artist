part of '../../core.dart';

/// Runtime model for a multi-value [PlainFilterCriterionDef.multi] holding `List<V>?`.
class PlainMvTildeFilterCriterionModel<V>
    extends PlainTildeFilterCriterionModel<V> {
  PlainMvTildeFilterCriterionModel({
    required super.tildeCriterionName,
    super.patchTildeCriterionName,
    required super.criterionName,
    required super.tildeSuffix,
  }) : super._(isMulti: true);

  List<V>? __normalizeValue(dynamic value) {
    if (value == null) {
      return null;
    }
    if (value is! List) {
      throw FilterCriterionTypeMismatchError(
        tildeCriterionName: tildeCriterionName,
        definedTildeCriterionType: List<V>,
        actualValue: value,
      );
    }
    for (final dynamic v in value) {
      if (v == null) {
        continue;
      }
      if (v is! V) {
        throw FilterCriterionTypeMismatchError(
          tildeCriterionName: tildeCriterionName,
          definedTildeCriterionType: V,
          actualValue: v,
        );
      }
    }
    return value is List<V> ? value : List<V>.from(value);
  }

  @override
  set _candidateUpdateValue(dynamic value) {
    super._candidateUpdateValue = __normalizeValue(value);
  }

  @override
  set _tempCurrentValue(dynamic value) {
    super._tempCurrentValue = __normalizeValue(value);
  }

  @override
  set _currentValue(dynamic value) {
    super._currentValue = __normalizeValue(value);
  }

  @override
  set _initialValue(dynamic value) {
    super._initialValue = __normalizeValue(value);
  }

  @override
  List<V>? get currentValue => _currentValue;

  @override
  List<V>? get initialValue => _initialValue;
}
