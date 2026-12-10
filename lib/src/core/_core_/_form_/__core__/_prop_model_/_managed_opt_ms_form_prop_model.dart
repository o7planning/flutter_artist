part of '../../../core.dart';

class ManagedOptMsFormPropModel<V> extends ManagedOptFormPropModel<V> {
  ManagedOptMsFormPropModel({
    required super.parent,
    required super.propName,
    super.patchPropName,
    required super.reloadCondition,
  }) : super._(selectionMode: OptSelectionMode.multi);

  @override
  List<V>? get currentValue => _currentValue;

  @override
  List<V>? get initialValue => _initialValue;

  List<V>? __normalizeValue(dynamic value) {
    if (value == null) {
      return null;
    }
    if (value is! List) {
      throw FormManagedOptMsMismatchError(
        propName: propName,
        definedPropType: V,
        actualValue: value,
      );
    }
    for (dynamic v in value) {
      if (v == null) {
        continue;
      }
      if (v is! V) {
        throw FormPropTypeMismatchError(
          propName: propName,
          definedPropType: V,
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
}
