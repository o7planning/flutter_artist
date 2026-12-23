# FlutterArtist — `FilterPatch` Architecture & Usage Guide

This document describes how to initialize, override, and programmatically query
a `FilterModel` using **`FilterPatch`** (strongly-typed subclasses) and
**`MapFilterPatch`** (ad-hoc map-backed patches), including default filter
initialization via `buildDefaultFilterPatch()`, tri-state `XVal` semantics, key
aliasing via `patchTildeCriterionName`, and cascading option resolution.

---

## 1. What Is `FilterPatch`?

A `FilterPatch` is an immutable-at-export payload carrying raw filter inputs
keyed by `patchTildeCriterionName` (which defaults to `tildeCriterionName`,
e.g., `"searchText~"`).

It is used in two scenarios:

1. **Initial default values:** Returned from `FilterModel.buildDefaultFilterPatch()`
   the first time a `FilterModel` initializes.
2. **Programmatic queries / overrides:** Passed into `query(filterPatch: ...)`,
   `queryAll(filterPatch: ...)`, `block.query(filterPatch: ...)`,
   `scalar.query(filterPatch: ...)`, `lovModel.query(filterPatch: ...)`, or
   `queryEmpty(filterPatch: ...)`.

Unlike mutating UI widgets directly:

- `FilterPatch` works even when a `FilterPanel` is not mounted.
- Option criteria (`ManagedOpt` / `LookupOpt`) are resolved sequentially from
  root to leaf so child option datasets reload with the resolved parent value.
- Only fields explicitly marked with `XVal.set(...)` are overwritten; omitted or
  `XVal.ignore()` entries leave the current value untouched (protecting any
  unrelated actively composing `TextField`).

---

## 2. Two Ways to Create a Filter Patch

### 2.1. Subclass `FilterPatch` (Strongly-Typed & Structured)

Use a dedicated subclass when a filter screen has a well-defined contract, is
reused across multiple buttons/deep links/modules, or benefits from compile-time
parameter checks.

Example (`Employee40aFilterPatch`):

```dart
class Employee40aFilterPatch extends FilterPatch {
  final String? searchText;
  final String? companyCode;
  final List<String> departmentCodes;

  Employee40aFilterPatch({
    super.source,
    required this.searchText,
    required this.companyCode,
    required this.departmentCodes,
  }) {
    setTildeCriterionValue("searchText~", searchText);
    setTildeCriterionValue("companyCode~", companyCode);
    setTildeCriterionValue("departmentCodes~", departmentCodes);
  }

  @override
  String toString() {
    return "searchText: $searchText, "
        "companyCode: $companyCode, "
        "departmentCodes: $departmentCodes";
  }
}
```

### 2.2. Use `MapFilterPatch` (Ad-Hoc for One or More Fields)

Use `MapFilterPatch` when you only need to patch one or a few fields on the fly
without defining a dedicated subclass:

```dart
// Patch a single field (all other criteria remain untouched).
await block.query(
  filterPatch: MapFilterPatch.fromValues({
    "searchText~": "john",
  }),
);

// Patch multiple fields with plain values (including `null` to clear a field).
await filterModel.queryAll(
  filterPatch: MapFilterPatch.fromValues(
    {
      "searchText~": null,
      "companyCode~": "VINFAST",
    },
    source: const FilterPatchSource("quick-preset"),
  ),
);

// Patch with explicit tri-state XVal entries.
await block.query(
  filterPatch: MapFilterPatch.fromXVals({
    "searchText~": const XVal.set("admin"),
    "companyCode~": const XVal.ignore(), // Explicitly leave untouched.
  }),
);
```

---

## 3. Tri-State Semantics (`XVal<T>`)

Every criterion key inside a `FilterPatch` has one of three states:

| Entry State | How to Express | Effect During Patching |
| :--- | :--- | :--- |
| **Omitted** | Do not call any setter for the key | Untouched (keeps current value) |
| **Ignored** | `ignoreTildeCriterion(key)` or `const XVal.ignore()` | Explicitly untouched |
| **Set** | `setTildeCriterionValue(key, val)` or `XVal.set(val)` | Applied via `extractPatchValue...` (including `null` to clear) |

---

## 4. `FilterPatch` & `MapFilterPatch` API Reference

### 4.1. `FilterPatch` Methods & Getters

| Member | Description |
| :--- | :--- |
| `FilterPatch({FilterPatchSource source = FilterPatchSource.unspecified})` | Base constructor attaching an optional business origin (`FilterPatchSource`). |
| `setTildeCriterionValue<T>(String patchTildeCriterionName, T? value)` | Marks the key to be patched with `value` (including `null`). |
| `setXVal<T>(String patchTildeCriterionName, XVal<T> xVal)` | Registers a raw `XVal<T>` entry for the key. |
| `ignoreTildeCriterion(String patchTildeCriterionName)` | Explicitly registers `const XVal.ignore()`. |
| `setValues(Map<String, Object?> values)` | Batch-registers plain key-value pairs wrapped in `XVal.set`. |
| `setXVals(Map<String, XVal<Object?>> values)` | Batch-registers explicit `XVal` entries. |
| `removeTildeCriterion(String patchTildeCriterionName)` | Removes a previously registered entry. |
| `clear()` | Clears all registered entries. |
| `getXVal(String patchTildeCriterionName)` | Returns the configured `XVal<Object?>?`, or `null` if absent. |
| `containsProp` / `containsTildeCriterion(String key)` | Checks whether the patch contains an entry for `key`. |
| `toPatchData()` | Exports an unmodifiable `Map<String, XVal<Object?>>`. |
| `isEmpty`, `isNotEmpty`, `length` | Collection helpers for registered entries. |

### 4.2. `MapFilterPatch` Factories

- `MapFilterPatch({super.source, Map<String, XVal<Object?>> patchData = const {}})`
- `MapFilterPatch.fromValues(Map<String, Object?> values, {FilterPatchSource source = FilterPatchSource.unspecified})`
- `MapFilterPatch.fromXVals(Map<String, XVal<Object?>> values, {FilterPatchSource source = FilterPatchSource.unspecified})`

---

## 5. `FilterPatchSource` (Identifying the Business Origin)

`FilterPatchSource` is a lightweight `Equatable` tag that lets your extraction
hooks distinguish *where* a patch came from (e.g., default initial filter, deep
link, or preset button):

```dart
class EmployeePatchSources {
  static const FilterPatchSource defaultStartup =
      FilterPatchSource('default-startup');
  static const FilterPatchSource deepLink =
      FilterPatchSource('deep-link');
}
```

Pass it when constructing any `FilterPatch` or `MapFilterPatch`. Inside
`extractPatchValueForPlainTildeCriterion` and
`extractPatchValueForOptTildeCriterion`, inspect `patchSource` to apply
source-specific rules.

---

## 6. Key Aliasing with `patchTildeCriterionName`

By default, a patch key matches the criterion's `tildeCriterionName` (e.g.,
`"searchText~"`). When external callers pass a different representation—such as
a company **code** instead of a `CompanyInfo` object—declare
`patchTildeCriterionName` on the criterion definition:

```dart
ManagedOptFilterCriterionDef<CompanyInfo>.singleSelection(
  criterionBaseName: "company",
  patchTildeCriterionName: "companyCode~",
  fieldName: 'companyId',
  toFieldValue: (CompanyInfo? rawValue) => SimpleVal.ofInt(rawValue?.id),
  children: [
    ManagedOptFilterCriterionDef<DepartmentInfo>.multiSelection(
      criterionBaseName: "departments",
      patchTildeCriterionName: "departmentCodes~",
      fieldName: 'departmentId',
      toFieldValue: (DepartmentInfo? rawValue) => SimpleVal.ofInt(rawValue?.id),
    ),
  ],
)
```

> **Validation:** Every key inside `FilterPatch.toPatchData()` is validated
> against `FilterModelStructure._allCriterionModelByPatchNameMap`. Unknown keys
> throw a `DevError` listing all valid patch criterion names.

---

## 7. Default Initialization: `buildDefaultFilterPatch()`

Override `buildDefaultFilterPatch()` on your `FilterModel` to supply baseline
values for the `FilterPanel` and initial query when the filter loads for the
first time (`!initiatedAtLeastOnce`):

```dart
@override
FilterPatch? buildDefaultFilterPatch() {
  return Employee40aFilterPatch(
    source: const FilterPatchSource('default-startup'),
    searchText: null,
    companyCode: "VINFAST",
    departmentCodes: ["VINFAST-FIN", "VINFAST-SALES"],
  );
}
```

### How it interacts with `DefaultSettingPolicy`

For option-backed criteria (`ManagedOpt` / `LookupOpt`), each tilde suffix can
configure `DefaultSettingPolicy` via `TildeCriterionConfig`:

- **`DefaultSettingPolicy.onInitialOnly` *(default)*:** Applies the default
  patch entry only on the very first load (`!initiatedAtLeastOnce`).
- **`DefaultSettingPolicy.onEveryLoad`:** Re-applies the default patch entry
  whenever a `ManagedOpt` criterion reloads its `XData` and its current value is
  `null`.

When both `buildDefaultFilterPatch()` and an explicit `query(filterPatch: ...)`
are present on the first load, the default baseline runs **first** and the
explicit `filterPatch` overrides it.

---

## 8. Extracting Patch Values in `FilterModel`

### 8.1. Plain Criteria: `extractPatchValueForPlainTildeCriterion()`

```dart
@override
Future<PlainValueWrap> extractPatchValueForPlainTildeCriterion({
  required FilterPatchSource patchSource,
  required String tildeCriterionName,
  required String criterionBaseName,
  required String patchTildeCriterionName,
  required Object? patchValue,
}) async {
  if (patchTildeCriterionName == "searchText~") {
    return PlainValueWrap.of(patchValue as String?);
  }
  return PlainValueWrap.of(patchValue);
}
```

Return `PlainValueWrap.ignore()` to skip applying a specific entry.

### 8.2. Option Criteria: `extractPatchValueForOptTildeCriterion()`

Called sequentially from root to leaf. For `ManagedOpt` criteria,
`optTildeCriterionXData` holds the loaded `XData`; for `LookupOpt` criteria,
`optTildeCriterionXData` is `null`.

```dart
@override
Future<OptValueWrap> extractPatchValueForOptTildeCriterion({
  required FilterPatchSource patchSource,
  required String optTildeCriterionName,
  required String optCriterionBaseName,
  required String patchTildeCriterionName,
  required Object? parentOptTildeCriterionValue,
  required OptSelectionMode optSelectionMode,
  required XData? optTildeCriterionXData,
  required Object? patchValue,
}) async {
  if (optTildeCriterionName == "company~") {
    final listXData = optTildeCriterionXData as ListXData<int, CompanyInfo>;
    final CompanyInfo? companyInfo = listXData.data.firstWhereOrNull(
      (c) => c.code == patchValue,
    );
    return OptValueWrap.single(companyInfo);
  } else if (optTildeCriterionName == "departments~") {
    final listXData = optTildeCriterionXData as ListXData<int, DepartmentInfo>;
    final List<String> departmentCodes =
        (patchValue as List?)?.cast<String>() ?? const [];
    final List<DepartmentInfo> departmentInfos = listXData.data
        .where((d) => departmentCodes.contains(d.code))
        .toList();
    return OptValueWrap.multi(departmentInfos);
  }
  return OptValueWrap.ignore();
}
```

> **Tip:** Prefer `firstWhereOrNull(...)` over `firstWhere(...)` when mapping
> codes/IDs from external patches so an unknown code resolves cleanly to `null`
> instead of throwing a `StateError`.

---

## 9. Methods That Accept `filterPatch`

| Caller | Signature | Behavior |
| :--- | :--- | :--- |
| `FilterModel` | `query({FilterPatch? filterPatch})` | Patches, commits immediately to the committed realm, and queries all **visible** bound `Block`s/`Scalar`s. |
| `FilterModel` | `queryAll({FilterPatch? filterPatch})` | Patches, commits immediately, and queries **all** bound `Block`s/`Scalar`s regardless of visibility. |
| `Block` | `query({FilterPatch? filterPatch, ...})` | Runs precheck first, applies patch & commits, then queries this `Block`. |
| `Scalar` | `query({FilterPatch? filterPatch, ...})` | Runs precheck first, applies patch & commits, then queries this `Scalar`. |
| `LovModel` | `query({FilterPatch? filterPatch, ...})` | Runs precheck first, applies patch & commits, then queries this `LovModel`. |
| `Block` / `LovModel` | `queryEmpty({FilterPatch? filterPatch, ...})` | Applies patch and transitions to an empty `LoadedFresh` state without calling `performQuery()`. |

### Precedence & Debounce Interaction

- Passing a non-null `filterPatch` always takes precedence over
  `FilterSyncDirective` and commits the resulting snapshot into the committed
  realm.
- When `filterPatch != null` is called outside an active hook cycle, any pending
  350ms `TextField` debounce is cancelled so the programmatic patch wins.
- When `filterPatch == null` is called on `filterModel.query()` / `queryAll()`
  while a 350ms `TextField` debounce is pending, the pending text snapshot is
  flushed first behind a sealed `OverlayX`.