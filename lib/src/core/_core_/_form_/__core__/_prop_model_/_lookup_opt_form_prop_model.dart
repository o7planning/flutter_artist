part of '../../../core.dart';

/// Property model for lookup-driven option fields (e.g., LOV, Autocomplete).
/// Does not own a form-managed [XData]; uses virtual ID-based comparison to
/// propagate cascade resets to child properties.
abstract class LookupOptFormPropModel<V> extends OptFormPropModel<V> {
  LookupOptFormPropModel._({
    required super.parent,
    required super.propName,
    required super.selectionMode,
  });

  bool _isSameSingleItem(dynamic a, dynamic b) {
    if (identical(a, b)) return true;
    if (a == null || b == null) return false;
    if (a is Identifiable && b is Identifiable) {
      return a.id == b.id;
    }
    return a == b;
  }

  /// Compares single or multi values using [Identifiable.id] when available,
  /// acting as a lightweight virtual [XData] equality check for cascade resets.
  bool isSameValueOrList(dynamic v1, dynamic v2) {
    if (identical(v1, v2)) return true;
    if (v1 == null || v2 == null) return false;

    if (selectionMode == OptSelectionMode.single) {
      return _isSameSingleItem(v1, v2);
    }

    final List list1 = v1 is List ? v1 : [v1];
    final List list2 = v2 is List ? v2 : [v2];
    if (list1.length != list2.length) return false;

    for (final item1 in list1) {
      final bool existsIn2 =
          list2.any((item2) => _isSameSingleItem(item1, item2));
      if (!existsIn2) return false;
    }
    for (final item2 in list2) {
      final bool existsIn1 =
          list1.any((item1) => _isSameSingleItem(item1, item2));
      if (!existsIn1) return false;
    }
    return true;
  }

  @override
  void _updateTempValueCascade({
    required Map<String, dynamic> updateValues,
  }) {
    if (!_valueUpdated && _markTempDirty) {
      final dynamic oldValue = _tempCurrentValue;
      final dynamic newValue = updateValues[propName];
      //
      _candidateUpdateValue = newValue;
      _valueUpdated = true;
      //
      final bool isSame = isSameValueOrList(oldValue, newValue);
      if (newValue == null || !isSame) {
        for (OptFormPropModel childItem in _children) {
          childItem._tempCurrentXData = null;
          updateValues[childItem.propName] = null;
          childItem._markTempDirty = true;
        }
      }
    }
    //
    for (OptFormPropModel childItem in _children) {
      childItem._updateTempValueCascade(
        updateValues: updateValues,
      );
    }
  }
}

// *****************************************************************************

class LookupOptSsFormPropModel<V> extends LookupOptFormPropModel<V> {
  LookupOptSsFormPropModel({
    required super.parent,
    required super.propName,
  }) : super._(selectionMode: OptSelectionMode.single);

  @override
  V? get currentValue => _currentValue;

  @override
  V? get initialValue => _initialValue;

  void __checkValue(dynamic value) {
    if (value == null) {
      return;
    }
    if (value is! V) {
      throw FormPropTypeMismatchError(
        propName: propName,
        definedPropType: V,
        actualValue: value,
      );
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
}

// *****************************************************************************

class LookupOptMsFormPropModel<V> extends LookupOptFormPropModel<V> {
  LookupOptMsFormPropModel({
    required super.parent,
    required super.propName,
  }) : super._(selectionMode: OptSelectionMode.multi);

  @override
  List<V>? get currentValue => _currentValue;

  @override
  List<V>? get initialValue => _initialValue;

  void __checkValue(dynamic value) {
    if (value == null) {
      return;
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
}
