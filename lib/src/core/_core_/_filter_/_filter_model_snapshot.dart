part of '../core.dart';

/// Read-only view or point-in-time snapshot of a filter model's tilde
/// criterion values, managed option datasets (`XData`), and commit state.
abstract interface class FilterModelSnapshot {
  /// Whether the filter workspace currently has uncommitted changes relative to
  /// the committed snapshot.
  bool get hasUncommittedChanges;

  /// Whether the draft workspace holds criteria differing from the committed
  /// snapshot.
  bool get hasUncommittedCriteriaChanges;

  /// Whether any criterion differs from its initial value.
  bool get isDirty;

  /// Current data state of the draft workspace.
  FilterDataState get draftDataState;

  /// Current data state of the committed snapshot.
  FilterDataState get committedDataState;

  /// Returns the value of [tildeCriterionName] cast to [V], or `null` if unset.
  V? getTildeCriterionValue<V>(String tildeCriterionName);

  /// Returns the managed option `XData` of [tildeCriterionName] cast to [X],
  /// or `null`.
  X? getManagedOptTildeCriterionXData<X>(String tildeCriterionName);

  /// Returns the raw option dataset (`XData.data`) for
  /// [managedOptTildeCriterionName], or `null` if unset.
  dynamic getManagedOptTildeCriterionData(String managedOptTildeCriterionName);

  /// Typed convenience helper for dropdown/chip widgets on `FilterPanel`.
  List<T> getManagedOptTildeCriterionItems<T>(
    String managedOptTildeCriterionName,
  );

  /// Returns `true` if [tildeCriterionName] currently holds a non-null value.
  bool hasValue(String tildeCriterionName);
}

dynamic _extractFilterDataFromXDataOrList(Object? raw) {
  if (raw == null) return null;
  if (raw is XData) return raw.data;
  return raw;
}

List<T> _extractFilterItemsFromRaw<T>(Object? raw) {
  final Object? data = _extractFilterDataFromXDataOrList(raw);
  if (data is List<T>) return data;
  if (data is Iterable) return data.whereType<T>().toList(growable: false);
  return const [];
}

/// Zero-allocation delegating view backed directly by [FilterModel] and
/// [FilterModelStructure]. Used by `FilterModel.snapshot` for synchronous reads.
final class _LiveFilterModelSnapshot implements FilterModelSnapshot {
  final FilterModel _filterModel;

  const _LiveFilterModelSnapshot(this._filterModel);

  FilterModelStructure get _structure => _filterModel._filterModelStructure;

  @override
  bool get hasUncommittedChanges => _filterModel.hasUncommittedChanges;

  @override
  bool get hasUncommittedCriteriaChanges =>
      _filterModel.hasUncommittedCriteriaChanges;

  @override
  bool get isDirty => _structure._isDirty();

  @override
  FilterDataState get draftDataState => _filterModel.draftDataState;

  @override
  FilterDataState get committedDataState => _filterModel.committedDataState;

  @override
  V? getTildeCriterionValue<V>(String tildeCriterionName) =>
      _structure._getCurrentCriterionValue(
        tildeCriterionName: tildeCriterionName,
      ) as V?;

  @override
  X? getManagedOptTildeCriterionXData<X>(String tildeCriterionName) =>
      _structure._getManagedOptTildeCriterionXData(tildeCriterionName) as X?;

  @override
  dynamic getManagedOptTildeCriterionData(
          String managedOptTildeCriterionName) =>
      _extractFilterDataFromXDataOrList(
        _structure._getManagedOptTildeCriterionXData(
          managedOptTildeCriterionName,
        ),
      );

  @override
  List<T> getManagedOptTildeCriterionItems<T>(
    String managedOptTildeCriterionName,
  ) =>
      _extractFilterItemsFromRaw<T>(
        _structure._getManagedOptTildeCriterionXData(
          managedOptTildeCriterionName,
        ),
      );

  @override
  bool hasValue(String tildeCriterionName) =>
      _structure._getCurrentCriterionValue(
        tildeCriterionName: tildeCriterionName,
      ) !=
      null;
}

/// Immutable point-in-time snapshot passed as `snapshotAtChange` into
/// `onPlainTildeCriterionChanged` and `onOptTildeCriterionChanged`.
///
/// Safe to read across `await` boundaries even if the user keeps typing.
final class _CapturedFilterModelSnapshot implements FilterModelSnapshot {
  final Map<String, dynamic> _values;
  final Map<String, XData?> _xDataMap;

  @override
  final bool hasUncommittedChanges;

  @override
  final bool hasUncommittedCriteriaChanges;

  @override
  final bool isDirty;

  @override
  final FilterDataState draftDataState;

  @override
  final FilterDataState committedDataState;

  _CapturedFilterModelSnapshot({
    required Map<String, dynamic> values,
    required Map<String, XData?> xDataMap,
    required this.hasUncommittedChanges,
    required this.hasUncommittedCriteriaChanges,
    required this.isDirty,
    required this.draftDataState,
    required this.committedDataState,
  })  : _values = Map<String, dynamic>.unmodifiable(values),
        _xDataMap = Map<String, XData?>.unmodifiable(xDataMap);

  @override
  V? getTildeCriterionValue<V>(String tildeCriterionName) =>
      _values[tildeCriterionName] as V?;

  @override
  X? getManagedOptTildeCriterionXData<X>(String tildeCriterionName) =>
      _xDataMap[tildeCriterionName] as X?;

  @override
  dynamic getManagedOptTildeCriterionData(
          String managedOptTildeCriterionName) =>
      _extractFilterDataFromXDataOrList(
          _xDataMap[managedOptTildeCriterionName]);

  @override
  List<T> getManagedOptTildeCriterionItems<T>(
    String managedOptTildeCriterionName,
  ) =>
      _extractFilterItemsFromRaw<T>(_xDataMap[managedOptTildeCriterionName]);

  @override
  bool hasValue(String tildeCriterionName) =>
      _values[tildeCriterionName] != null;
}
