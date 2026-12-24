# FilterModelSnapshot

`FilterModelSnapshot` brings the exact same point-in-time read-only contract of `FormModelSnapshot` to the `Filter` architecture—with `tildeCriterionName` symmetrically mirroring `propName`.

By routing all reads through `FilterModelSnapshot` and retiring direct mutable getters (`getTildeCriterionValue`, `findOptFilterCriterion`, etc.), `flutter_artist` cleanly separates interactive workspace reads from asynchronous hook execution.

---

## 1. Why `FilterModelSnapshot` Matters

`FilterModel` actually has **even higher concurrency risk** than `FormModel` because it manages two distinct realms simultaneously:

- **Draft Realm:** The interactive workspace where users type or select values in `FilterPanel` (with a 350ms debounce and non-blocking `OverlayX`).
- **Committed Realm:** The snapshot consumed by bound `Block`s and `Scalar`s when executing queries.

Without `FilterModelSnapshot`:

1. **Cross-Field Drift During Debounce & Async Hooks:**
   In `onPlainTildeCriterionChanged` and `onOptTildeCriterionChanged`, reading live getters across an `await` boundary could observe newer values typed after the hook was scheduled.
2. **Confusion Between `FilterModelSnapshot` and `FilterCriteriaSnapshot`:**
   - `FilterCriteriaSnapshot<FILTER_CRITERIA>` represents the compiled query payload (`Success` / `Error` wrapping `filterCriteria` and `filterCriteriaMap`).
   - `FilterModelSnapshot` represents the raw tilde criterion values, managed option datasets (`XData`), and commit/dirty metadata.
3. **Preventing Backdoors via Mutable Criterion Models:**
   Hiding `find*` methods prevents external code from holding references to mutable `TildeFilterCriterionModel` instances and bypassing snapshot isolation.

---

## 2. Two Implementations, One Interface

| Implementation | Where It Is Used | Behavior |
| --- | --- | --- |
| `_LiveFilterModelSnapshot` | `filterModel.snapshot` (synchronous reads in `FilterPanel.build()`) | Zero-allocation delegating view backed directly by `FilterModel` and `FilterModelStructure`. |
| `_CapturedFilterModelSnapshot` | `snapshotAtChange` parameter in `onPlainTildeCriterionChanged` / `onOptTildeCriterionChanged` | Immutable point-in-time copy backed by `Map.unmodifiable`. Safe across `await` boundaries. |

---

## 3. API Reference

```dart
abstract interface class FilterModelSnapshot {
  bool get hasUncommittedChanges;
  bool get hasUncommittedCriteriaChanges;
  bool get isDirty;
  FilterDataState get draftDataState;
  FilterDataState get committedDataState;

  V? getTildeCriterionValue<V>(String tildeCriterionName);
  X? getManagedOptTildeCriterionXData<X>(String tildeCriterionName);

  /// Returns the raw option dataset (`XData.data`) for [managedOptTildeCriterionName], or `null`.
  dynamic getManagedOptTildeCriterionData(String managedOptTildeCriterionName);

  /// Typed convenience helper for dropdown/chip widgets on `FilterPanel`.
  List<T> getManagedOptTildeCriterionItems<T>(
    String managedOptTildeCriterionName,
  );

  bool hasValue(String tildeCriterionName);
}
```

---

## 4. Usage Examples

### A. Inside `FilterPanel.build()` (Synchronous, Zero-Allocation)

Use `filterModel.snapshot` to read criterion values and populate dropdown/chip items cleanly:

```dart
FaFormBuilderDropdown<DepartmentInfo>(
  name: 'department~',
  labelText: 'Department',
  items: filterModel.snapshot.getManagedOptTildeCriterionItems<DepartmentInfo>(
    'department~',
  ),
  getItemText: (item) => item.name,
)
```

### B. Inside Async Change Hooks (`snapshotAtChange`)

Read cross-criterion values from `snapshotAtChange` to keep derived checks and decisions consistent even while the user keeps typing:

```dart
@override
Future<OnChangeDirective> onOptTildeCriterionChanged({
  required String tildeCriterionName,
  required String criterionBaseName,
  required OptSelectionMode optSelectionMode,
  required XData? optTildeCriterionXData,
  required dynamic oldValue,
  required dynamic newValue,
  required FilterModelSnapshot snapshotAtChange,
}) async {
  if (tildeCriterionName == 'company~') {
    final bool hasSearchText = snapshotAtChange.hasValue('searchText~');
    // Use snapshotAtChange safely across await boundaries...
  }
  return OnChangeDirective.continueDefault;
}
```

---

## 5. Symmetry Summary: Form vs. Filter

| Concept | Form (`FormModel`) | Filter (`FilterModel`) |
| --- | --- | --- |
| Snapshot Interface | `FormModelSnapshot` | `FilterModelSnapshot` |
| Live Getter (UI) | `formModel.snapshot` | `filterModel.snapshot` |
| Captured Hook Param | `snapshotAtChange` | `snapshotAtChange` |
| Key Identifier | `propName` | `tildeCriterionName` |
| Typed Items Helper | `getManagedOptPropItems<T>()` | `getManagedOptTildeCriterionItems<T>()` |