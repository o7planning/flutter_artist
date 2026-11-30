part of '../../core.dart';

/// Lookup Options TildeCriterion with Multi Selections.
class LookupOptMsTildeFilterCriterionModel<V>
    extends LookupOptTildeFilterCriterionModel<V> {
  LookupOptMsTildeFilterCriterionModel({
    required super.parent,
    required super.tildeCriterionName,
    super.patchTildeCriterionName,
    required super.criterionName,
    required super.tildeSuffix,
    required super.defaultSettingPolicy,
    required super.parentMatchSuffix,
    super.children = const [],
  }) : super._(selectionMode: OptSelectionMode.multi);

  void __checkValue(dynamic value) {
    if (value == null) {
      return;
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
  }

  @override
  set _candidateUpdateValue(dynamic value) {
    __checkValue(value);
    super._candidateUpdateValue = value;
  }

  @override
  set _tempCurrentValue(dynamic value) {
    __checkValue(value);
    super._tempCurrentValue = value;
  }

  @override
  set _currentValue(dynamic value) {
    __checkValue(value);
    super._currentValue = value;
  }

  @override
  set _initialValue(dynamic value) {
    __checkValue(value);
    super._initialValue = value;
  }

  @override
  List<V>? get currentValue => _currentValue;

  @override
  List<V>? get initialValue => _initialValue;
}