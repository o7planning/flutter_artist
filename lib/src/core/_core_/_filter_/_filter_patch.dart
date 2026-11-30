part of '../core.dart';

/// Base class for filter patch payloads passed into `FilterModel.query()`,
/// `FilterModel.queryAll()`, `Block.query()`, `Scalar.query()`, or `LovModel.query()`.
///
/// Subclasses or [MapFilterPatch] populate criterion entries using
/// [setTildeCriterionValue], [setXVal], or [ignoreTildeCriterion], which are
/// exported into an unmodifiable map via [toPatchData].
abstract class FilterPatch extends Equatable {
  final FilterPatchSource source;

  final Map<String, XVal<Object?>> _allXVals = {};

  FilterPatch({
    this.source = FilterPatchSource.unspecified,
  });

  /// Exports all configured patch entries as an unmodifiable map keyed by
  /// `patchTildeCriterionName`.
  Map<String, XVal<Object?>> toPatchData() {
    return Map<String, XVal<Object?>>.unmodifiable(
      Map<String, XVal<Object?>>.of(_allXVals),
    );
  }

  /// Registers a raw [XVal] entry for [patchTildeCriterionName].
  void setXVal<T>(
    String patchTildeCriterionName,
    XVal<T> xVal,
  ) {
    _validatePatchTildeCriterionName(patchTildeCriterionName);
    _allXVals[patchTildeCriterionName] = XVal<Object?>(
      use: xVal.use,
      value: xVal.value,
    );
  }

  /// Marks [patchTildeCriterionName] to be patched with [value] (including `null`).
  void setTildeCriterionValue<T>(
    String patchTildeCriterionName,
    T? value,
  ) {
    setXVal<T>(patchTildeCriterionName, XVal<T>.set(value));
  }

  /// Explicitly marks [patchTildeCriterionName] to be ignored during patching.
  void ignoreTildeCriterion(String patchTildeCriterionName) {
    setXVal<Object?>(
      patchTildeCriterionName,
      const XVal<Object?>.ignore(),
    );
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
      setTildeCriterionValue<Object?>(entry.key, entry.value);
    }
  }

  /// Removes a previously registered [patchTildeCriterionName] entry from this patch.
  void removeTildeCriterion(String patchTildeCriterionName) {
    _allXVals.remove(patchTildeCriterionName);
  }

  /// Clears all registered patch entries.
  void clear() {
    _allXVals.clear();
  }

  /// Returns the [XVal] configured for [patchTildeCriterionName], or `null` if absent.
  XVal<Object?>? getXVal(String patchTildeCriterionName) =>
      _allXVals[patchTildeCriterionName];

  /// Whether this patch contains an entry for [patchTildeCriterionName].
  bool containsTildeCriterion(String patchTildeCriterionName) =>
      _allXVals.containsKey(patchTildeCriterionName);

  bool get isEmpty => _allXVals.isEmpty;

  bool get isNotEmpty => _allXVals.isNotEmpty;

  int get length => _allXVals.length;

  void _validatePatchTildeCriterionName(String patchTildeCriterionName) {
    if (!NameUtils.isValidTildeFilterCriterionName(patchTildeCriterionName) &&
        !NameUtils.isValidFilterCriterionName(patchTildeCriterionName)) {
      throw TildeFilterCriterionNameInvalidError(
        tildeCriterionName: patchTildeCriterionName,
      );
    }
  }

  @override
  List<Object?> get props => [
        source,
        for (final entry in _allXVals.entries)
          (entry.key, entry.value.use, entry.value.value),
      ];
}

/// Ad-hoc map-backed [FilterPatch] for patching arbitrary subsets of filter
/// criteria without defining a dedicated [FilterPatch] subclass.
class MapFilterPatch extends FilterPatch {
  MapFilterPatch({
    super.source,
    Map<String, XVal<Object?>> patchData = const {},
  }) {
    setXVals(patchData);
  }

  /// Creates a [MapFilterPatch] from plain key-value pairs.
  /// Every entry in [values] will be applied (including `null` values).
  factory MapFilterPatch.fromValues(
    Map<String, Object?> values, {
    FilterPatchSource source = FilterPatchSource.unspecified,
  }) {
    return MapFilterPatch(source: source)..setValues(values);
  }

  /// Creates a [MapFilterPatch] from explicit [XVal] entries.
  factory MapFilterPatch.fromXVals(
    Map<String, XVal<Object?>> values, {
    FilterPatchSource source = FilterPatchSource.unspecified,
  }) {
    return MapFilterPatch(source: source, patchData: values);
  }
}
