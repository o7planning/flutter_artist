part of '../../core.dart';

///
/// Managed Options TildeCriterion with Multi Selections.
///
class ManagedOptMsTildeFilterCriterionModel<V>
    extends ManagedOptTildeFilterCriterionModel<V> {
  ManagedOptMsTildeFilterCriterionModel({
    required super.parent,
    required super.tildeCriterionName,
    super.patchTildeCriterionName,
    required super.criterionName,
    required super.tildeSuffix,
    required super.defaultSettingPolicy,
    required super.parentMatchSuffix,
  }) : super._(selectionMode: OptSelectionMode.multi, children: const []);

  List<V>? __normalizeValue(dynamic value) {
    if (value == null) {
      return null;
    }
    if (value is! List) {
      throw FilterManagedOptMsMismatchError(
        tildeCriterionName: tildeCriterionName,
        definedTildeCriterionType: V,
        actualValue: value,
      );
    }
    for (dynamic v in value) {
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
