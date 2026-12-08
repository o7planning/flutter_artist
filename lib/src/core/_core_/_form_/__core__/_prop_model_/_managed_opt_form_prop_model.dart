part of '../../../core.dart';

abstract class ManagedOptFormPropModel<V> extends OptFormPropModel<V> {
  final ManagedOptPropReload reloadCondition;

  bool _markToReload = false;
  int _loadCount = 0;

  int get loadCount => _loadCount;

  ///
  /// In most cases this value is [OptSelectionMode.single].
  /// For example a Dropdown that only allows selection of one element.
  ///
  /// IMPORTANT:
  ///
  /// Make sure you set the appropriate value for this property, otherwise an error will occur.
  /// For example: An error occurs when the library tries to set multiple selection values for the Dropdown.
  ///
  ManagedOptFormPropModel._({
    required super.parent,
    required super.propName,
    super.patchPropName,
    required this.reloadCondition,
    required super.selectionMode,
  });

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
      bool isSame;
      if (_tempCurrentXData != null) {
        if (selectionMode == OptSelectionMode.single) {
          isSame = _tempCurrentXData!.isSame(
            item1: oldValue,
            item2: newValue,
          );
        } else {
          isSame = _tempCurrentXData!.isSameItemOrItemList(
            itemOrItemList1: oldValue,
            itemOrItemList2: newValue,
          );
        }
      } else {
        isSame = false;
      }
      //
      if (_tempCurrentXData == null || newValue == null || !isSame) {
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
