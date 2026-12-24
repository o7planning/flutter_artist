part of '../../core.dart';

abstract interface class FormModelSnapshot {
  FormMode get formMode;
  bool get isDirty;

  V? getPropValue<V>(String propName);
  X? getManagedOptPropXData<X>(String propName);

  /// Returns the raw option dataset (`XData.data`) for [managedOptPropName],
  /// or `null` if unset.
  dynamic getManagedOptPropData(String managedOptPropName);

  /// Typed convenience helper for dropdown/list widgets on `FormView`.
  List<T> getManagedOptPropItems<T>(String managedOptPropName);

  bool hasValue(String propName);
}

dynamic _extractDataFromXDataOrList(Object? raw) {
  if (raw == null) return null;
  if (raw is XData) return raw.data;
  return raw;
}

List<T> _extractItemsFromRaw<T>(Object? raw) {
  final Object? data = _extractDataFromXDataOrList(raw);
  if (data is List<T>) return data;
  if (data is Iterable) return data.whereType<T>().toList(growable: false);
  return const [];
}

/// Zero-allocation delegating view backed directly by [FormModelStructure].
/// Used by `BaseFormModel.snapshot` for synchronous reads (e.g., inside `build()`).
final class _LiveFormModelSnapshot implements FormModelSnapshot {
  final FormModelStructure _structure;

  const _LiveFormModelSnapshot(this._structure);

  @override
  FormMode get formMode => _structure.formModel.formMode;

  @override
  bool get isDirty => _structure.formModel.isDirty();

  @override
  V? getPropValue<V>(String propName) =>
      _structure._getCurrentPropValue(propName: propName) as V?;

  @override
  X? getManagedOptPropXData<X>(String propName) =>
      _structure._getCurrentManagedOptPropXData(propName: propName) as X?;

  @override
  dynamic getManagedOptPropData(String managedOptPropName) =>
      _extractDataFromXDataOrList(
        _structure._getCurrentManagedOptPropXData(propName: managedOptPropName),
      );

  @override
  List<T> getManagedOptPropItems<T>(String managedOptPropName) =>
      _extractItemsFromRaw<T>(
        _structure._getCurrentManagedOptPropXData(propName: managedOptPropName),
      );

  @override
  bool hasValue(String propName) =>
      _structure._getCurrentPropValue(propName: propName) != null;
}

/// Immutable point-in-time snapshot passed as `snapshotAtChange` into
/// `onPlainPropChanged` and `onOptPropChanged`.
///
/// Safe to read across `await` boundaries even if the user keeps typing.
final class _CapturedFormModelSnapshot implements FormModelSnapshot {
  final Map<String, dynamic> _values;
  final Map<String, XData?> _xDataMap;

  @override
  final FormMode formMode;

  @override
  final bool isDirty;

  _CapturedFormModelSnapshot({
    required Map<String, dynamic> values,
    required Map<String, XData?> xDataMap,
    required this.formMode,
    required this.isDirty,
  })  : _values = Map<String, dynamic>.unmodifiable(values),
        _xDataMap = Map<String, XData?>.unmodifiable(xDataMap);

  @override
  V? getPropValue<V>(String propName) => _values[propName] as V?;

  @override
  X? getManagedOptPropXData<X>(String propName) => _xDataMap[propName] as X?;

  @override
  dynamic getManagedOptPropData(String managedOptPropName) =>
      _extractDataFromXDataOrList(_xDataMap[managedOptPropName]);

  @override
  List<T> getManagedOptPropItems<T>(String managedOptPropName) =>
      _extractItemsFromRaw<T>(_xDataMap[managedOptPropName]);

  @override
  bool hasValue(String propName) => _values[propName] != null;
}
