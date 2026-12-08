part of '../../core.dart';

/// Base class for form patch payloads passed into `Block.prepareFormToCreateItem()`
/// or `FormModel.patchFormFields()`.
///
/// Subclasses or [MapFormPatch] populate field values using [setPropValue],
/// [setXVal], or [ignoreProp], which are normalized into an unmodifiable map
/// via [toPatchData].
abstract class FormPatch {
  final FormPatchSource source;
  FormAction formAction = FormAction.create;

  final Map<String, XVal<Object?>> _allXVals = {};

  FormPatch({
    this.source = FormPatchSource.unspecified,
  });

  /// Exports all configured patch entries as an unmodifiable map keyed by
  /// `patchPropName`.
  Map<String, XVal<Object?>> toPatchData() {
    return Map<String, XVal<Object?>>.unmodifiable(
      Map<String, XVal<Object?>>.of(_allXVals),
    );
  }

  /// Registers a raw [XVal] entry for [patchPropName].
  void setXVal<T>(
    String patchPropName,
    XVal<T> xVal,
  ) {
    _validatePatchPropName(patchPropName);
    _allXVals[patchPropName] = XVal<Object?>(
      use: xVal.use,
      value: xVal.value,
    );
  }

  /// Marks [patchPropName] to be patched with [value] (including `null`).
  void setPropValue<T>(
    String patchPropName,
    T? value,
  ) {
    setXVal<T>(patchPropName, XVal<T>.set(value));
  }

  /// Explicitly marks [patchPropName] to be ignored during patching.
  void ignoreProp(String patchPropName) {
    setXVal<Object?>(patchPropName, const XVal<Object?>.ignore());
  }

  /// Batch-registers multiple [XVal] entries.
  void setXVals(Map<String, XVal<Object?>> values) {
    for (final entry in values.entries) {
      setXVal<Object?>(entry.key, entry.value);
    }
  }

  /// Batch-registers multiple direct values (each wrapped in [XVal.set]).
  void setValues(Map<String, Object?> values) {
    for (final entry in values.entries) {
      setPropValue<Object?>(entry.key, entry.value);
    }
  }

  /// Removes a previously registered [patchPropName] entry from this patch.
  void removeProp(String patchPropName) {
    _allXVals.remove(patchPropName);
  }

  /// Clears all registered patch entries.
  void clear() {
    _allXVals.clear();
  }

  /// Returns the [XVal] configured for [patchPropName], or `null` if absent.
  XVal<Object?>? getXVal(String patchPropName) => _allXVals[patchPropName];

  /// Whether this patch contains an entry for [patchPropName].
  bool containsProp(String patchPropName) =>
      _allXVals.containsKey(patchPropName);

  bool get isEmpty => _allXVals.isEmpty;

  bool get isNotEmpty => _allXVals.isNotEmpty;

  int get length => _allXVals.length;

  void _validatePatchPropName(String patchPropName) {
    FormPropNameObj.parse(propName: patchPropName);
  }
}

/// Ad-hoc map-backed [FormPatch] for patching arbitrary subsets of form fields
/// without defining a dedicated [FormPatch] subclass.
class MapFormPatch extends FormPatch {
  MapFormPatch({
    super.source,
    Map<String, XVal<Object?>> patchData = const {},
  }) {
    setXVals(patchData);
  }

  /// Creates a [MapFormPatch] from plain key-value pairs.
  /// Every entry in [values] will be applied (including `null` values).
  factory MapFormPatch.fromValues(
    Map<String, Object?> values, {
    FormPatchSource source = FormPatchSource.unspecified,
  }) {
    return MapFormPatch(source: source)..setValues(values);
  }

  /// Creates a [MapFormPatch] from explicit [XVal] entries.
  factory MapFormPatch.fromXVals(
    Map<String, XVal<Object?>> values, {
    FormPatchSource source = FormPatchSource.unspecified,
  }) {
    return MapFormPatch(source: source, patchData: values);
  }
}
