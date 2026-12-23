# FlutterArtist — `FormPatch` Architecture & Usage Guide

This document describes how to initialize, override, and programmatically patch a `FormModel` (`BlockFormModel`, `StageFormModel`, `TaskFormModel`) using **`FormPatch`** (strongly-typed subclasses) and **`MapFormPatch`** (ad-hoc map-backed patches). It covers creation-mode defaults via `buildDefaultCreationFormPatch()`, patching an active form in edit mode via `patchFormFields()`, tri-state `XVal` semantics, key aliasing via `patchPropName`, and selective debounce reconciliation.

## 1. What Is `FormPatch`?

A `FormPatch` is an immutable-at-export payload carrying raw form inputs keyed by `patchPropName` (which defaults to `propName`, e.g., `"email"`).

Unlike mutating UI widgets directly:

- `FormPatch` works cleanly across `BlockFormView`, `StageFormView`, and `TaskFormView`, even before a field is focused or interacted with.
- Option properties (`ManagedOpt` / `LookupOpt`) are resolved sequentially from root to leaf so child option datasets (`XData`) reload using the resolved parent value.
- Only fields explicitly marked with `XVal.set(...)` are applied; omitted or `XVal.ignore()` entries leave the current field value untouched.

## 2. Role of `FormPatch`: Creation Mode vs. Edit Mode

`FormPatch` serves two distinct lifecycle roles on a form:

| Scenario | Entry Point | `setForInitial` | Effect on `isDirty()` & `initialFormData` | Effect on Active `TextField` Debounce |
| :--- | :--- | :--- | :--- | :--- |
| **Create new item** (default toolbar Create button) | `BlockFormModel.buildDefaultCreationFormPatch(...)` | `true` | Baseline values become the new initial snapshot (`isDirty()` starts `false`). | Previous edit-mode debounce is cancelled when entering creation mode. |
| **Create new item** (explicit patch) | `block.prepareFormToCreateItem(formPatch: ..., initDirty: ...)` | `true` | Overrides defaults; `initDirty` controls whether Save is enabled immediately. | Previous edit-mode debounce is cancelled before initializing the form. |
| **Edit mode / Compose mode** (patch live form) | `formModel.patchFormFields(formPatch: ...)` | `false` | Updates only current values; `initialFormData` is preserved so `isDirty()` becomes `true`. | Reconciles selectively via `_reconcilePendingDebounceWithPatch()` without clobbering unrelated composing `TextField`s. |

### 2.1. Creating a New Item on a Form

When a block enters creation mode (`domainData == null`):

1. If `block.prepareFormToCreateItem(formPatch: ...)` is called with an explicit `FormPatch`, that patch is used directly.
2. Otherwise (e.g., clicking the **Create** button on `BlockControlBar`), `BlockFormModel.buildDefaultCreationFormPatch(...)` is called synchronously to provide default creation values.
3. Plain properties are resolved via `extractPatchValueForPlainProp(...)` with `setForInitial: true`.
4. Option properties (`ManagedOpt` / `LookupOpt`) are resolved top-down via `extractPatchValueForOptProp(...)`.
5. On completion, `_setInitialFormDataForItemFirstLoad()` snapshots the populated values as `initialFormData`.

### 2.2. Patching a `FormView` Already in Edit Mode

When editing an existing item (`FormMode.edit`) or composing a `Task`/`Stage` form (`FormMode.compose`):

1. Call `await formModel.patchFormFields(formPatch: ...)`.
2. Plain properties are resolved via `extractPatchValueForPlainProp(...)` with `setForInitial: false`.
3. Option properties are resolved top-down via `extractPatchValueForOptProp(...)`. If a parent option changes, dependent child options are cleared/reloaded via cascade.
4. `BaseFormModel` tracks **only** the properties actually modified by the patch (`patchedPlainPropNames` plus option properties changed relative to `prePatchOptValues`).
5. `_formKeyPatchValue()` force-overwrites those patched fields in the UI while protecting unrelated actively composing `TextField`s.
6. `_reconcilePendingDebounceWithPatch()` cancels or updates any queued 350ms text debounce snapshot so a later timer flush never reverts a patched value.
7. `initialFormData` remains unchanged, so `isDirty()` accurately reflects unsaved modifications and enables the Save / Reset buttons.

## 3. Two Ways to Create a `FormPatch`

### 3.1. Subclass `FormPatch` (Strongly-Typed & Structured)

Use a dedicated subclass when a form patch has a well-defined contract, is reused across multiple buttons/workflows, or benefits from compile-time parameter checks.

Example (`Supplier26aFormPatch`):

```dart
class Supplier26aFormPatch extends FormPatch {
  String get email => getXVal("email")?.value as String? ?? "";

  String? get supplierTypeCode => getXVal("supplierTypeCode")?.value as String?;

  String get address => getXVal("address")?.value as String? ?? "";

  String get phone => getXVal("phone")?.value as String? ?? "";

  Supplier26aFormPatch({
    super.source,
    required String email,
    required String? supplierTypeCode,
    required String address,
    required String phone,
  }) {
    setPropValue("email", email);
    setPropValue("supplierTypeCode", supplierTypeCode);
    setPropValue("address", address);
    setPropValue("phone", phone);
  }

  Supplier26aFormPatch.defaultForTest()
      : this(
          email: "testEmail@example.com",
          // DI = Distributors
          supplierTypeCode: "DI",
          address: "Test Address",
          phone: "123456789",
        );
}
```

### 3.2. Use `MapFormPatch` (Ad-Hoc for One or More Fields)

Use `MapFormPatch` when you only need to patch one or a few fields on the fly without defining a dedicated subclass:

```dart
// Patch a single field (all other fields remain untouched).
await formModel.patchFormFields(
  formPatch: MapFormPatch.fromValues({
    "email": "support@example.com",
  }),
);

// Patch multiple fields with plain values (including `null` to clear a field).
await block.prepareFormToCreateItem(
  formPatch: MapFormPatch.fromValues(
    {
      "supplierTypeCode": null,
      "active": true,
    },
    source: const FormPatchSource("quick-create"),
  ),
);

// Patch with explicit tri-state XVal entries.
await formModel.patchFormFields(
  formPatch: MapFormPatch.fromXVals({
    "email": const XVal.set("admin@example.com"),
    "phone": const XVal.ignore(), // Explicitly leave untouched.
  }),
);
```

## 4. Tri-State Semantics (`XVal<T>`)

Every property key inside a `FormPatch` has one of three states:

| Entry State | How to Express | Effect During Patching |
| :--- | :--- | :--- |
| **Omitted** | Do not call any setter for the key | Untouched (keeps current value) |
| **Ignored** | `ignoreProp(key)` or `const XVal.ignore()` | Explicitly untouched |
| **Set** | `setPropValue(key, val)` or `XVal.set(val)` | Applied via `extractPatchValue...` (including `null` to clear) |

## 5. `FormPatch` & `MapFormPatch` API Reference

### 5.1. `FormPatch` Methods & Getters

| Member | Description |
| :--- | :--- |
| `FormPatch({FormPatchSource source = FilterPatchSource.unspecified})` | Base constructor attaching an optional business origin (`FormPatchSource`). |
| `setPropValue<T>(String patchPropName, T? value)` | Marks the key to be patched with `value` (including `null`). |
| `setXVal<T>(String patchPropName, XVal<T> xVal)` | Registers a raw `XVal<T>` entry for the key. |
| `ignoreProp(String patchPropName)` | Explicitly registers `const XVal.ignore()`. |
| `setValues(Map<String, Object?> values)` | Batch-registers plain key-value pairs wrapped in `XVal.set`. |
| `setXVals(Map<String, XVal<Object?>> values)` | Batch-registers explicit `XVal` entries. |
| `removeProp(String patchPropName)` | Removes a previously registered entry. |
| `clear()` | Clears all registered entries. |
| `getXVal(String patchPropName)` | Returns the configured `XVal<Object?>?`, or `null` if absent. |
| `containsProp(String patchPropName)` | Checks whether the patch contains an entry for `patchPropName`. |
| `toPatchData()` | Exports an unmodifiable `Map<String, XVal<Object?>>`. |
| `isEmpty`, `isNotEmpty`, `length` | Collection helpers for registered entries. |

### 5.2. `MapFormPatch` Factories

- `MapFormPatch({super.source, Map<String, XVal<Object?>> patchData = const {}})`
- `MapFormPatch.fromValues(Map<String, Object?> values, {FormPatchSource source = FormPatchSource.unspecified})`
- `MapFormPatch.fromXVals(Map<String, XVal<Object?>> values, {FormPatchSource source = FormPatchSource.unspecified})`

## 6. `FormPatchSource` (Identifying the Business Origin)

`FormPatchSource` is a lightweight `Equatable` tag that lets your extraction hooks distinguish *where* a patch came from (e.g., default creation, cloning an item, or creating from a related document):

```dart
class SupplierPatchSources {
  static const FormPatchSource defaultCreate = FormPatchSource('default-create');
  static const FormPatchSource clone = FormPatchSource('clone');
}
```

Pass it when constructing any `FormPatch` or `MapFormPatch`, and inspect `patchSource` inside `extractPatchValueForPlainProp` and `extractPatchValueForOptProp`.

## 7. Key Aliasing with `patchPropName`

By default, a patch key matches the property's `propName` (e.g., `"email"`). When external callers pass a different representation—such as a supplier type **code** (`"DI"`) instead of a `SupplierTypeInfo` object—declare `patchPropName` on the property definition:

```dart
ManagedOptFormPropDef<SupplierTypeInfo>.singleSelection(
  propName: 'supplierType',
  patchPropName: 'supplierTypeCode',
)
```

> **Validation:** Every key inside `FormPatch.toPatchData()` is validated against `FormModelStructure._allPropModelByPatchNameMap`. Unknown keys throw a `DevError` listing all valid patch property names.

## 8. Default Creation Initialization: `buildDefaultCreationFormPatch()`

Override `buildDefaultCreationFormPatch()` on your `BlockFormModel` to supply default values whenever the form enters creation mode without an explicit `FormPatch`:

```dart
@override
FormPatch? buildDefaultCreationFormPatch({
  required BlockAncestorContext ancestorContext,
  required EmptyAdditionalFormRelatedData additionalFormRelatedData,
}) {
  return MapFormPatch.fromValues({"supplierTypeCode": null});
}
```

## 9. Extracting Patch Values in `FormModel`

### 9.1. Plain Properties: `extractPatchValueForPlainProp()`

```dart
@override
Future<PlainValueWrap> extractPatchValueForPlainProp({
  required FormPatchSource patchSource,
  required String propName,
  required String patchPropName,
  required Object? patchValue,
}) async {
  if (patchPropName == "email") {
    return PlainValueWrap.useIfNotNull(patchValue as String?);
  }
  if (patchPropName == "address") {
    return PlainValueWrap.useIfNotNull(patchValue as String?);
  }
  if (patchPropName == "phone") {
    return PlainValueWrap.useIfNotNull(patchValue as String?);
  }
  return PlainValueWrap.of(patchValue);
}
```

- Return `PlainValueWrap.useIfNotNull(value)` to ignore `null` values and keep the existing field value.
- Return `PlainValueWrap.ignore()` to skip applying a specific entry.

### 9.2. Option Properties: `extractPatchValueForOptProp()`

Called sequentially from root to leaf. For `ManagedOpt` properties, `optPropXData` holds the loaded `XData`; for `LookupOpt` properties, `optPropXData` is `null`.

```dart
@override
Future<OptValueWrap> extractPatchValueForOptProp({
  required FormPatchSource patchSource,
  required String optPropName,
  required String patchPropName,
  required OptSelectionMode optSelectionMode,
  required XData? optPropXData,
  required Object? parentOptPropValue,
  required Object? patchValue,
}) async {
  if (optPropName == "supplierType") {
    if (patchValue == null) {
      return OptValueWrap.single(null);
    }
    if (patchValue is SupplierTypeInfo) {
      return OptValueWrap.single(patchValue);
    }
    final listXData = optPropXData as ListXData<int, SupplierTypeInfo>;
    final String? supplierTypeCode = patchValue as String?;

    final SupplierTypeInfo? supplierType = listXData.data.firstWhereOrNull(
      (s) => s.code == supplierTypeCode,
    );
    return OptValueWrap.single(supplierType);
  }
  return OptValueWrap.ignore();
}
```

Return `OptValueWrap.ignore()` to skip applying a specific entry and keep the current selection.

## 10. Methods That Accept `FormPatch`

| Caller | Signature | Behavior |
| :--- | :--- | :--- |
| `Block` | `prepareFormToCreateItem({FormPatch? formPatch, bool initDirty = false})` | Switches the block to creation mode, cancels any edit-mode debounce, initializes the form with `formPatch` (or `buildDefaultCreationFormPatch()`), and sets `initialFormData`. |
| `BlockFormModel` | `patchFormFields({required FormPatch formPatch})` | Patches the live form in place (`setForInitial: false`), preserving `initialFormData` and reconciling any pending 350ms text debounce selectively. |
| `StageFormModel` | `patchFormFields({required FormPatch formPatch})` | Same as `BlockFormModel.patchFormFields()` for a `Stage` form inside a `Prozess`. |
| `TaskFormModel` | `patchFormFields({required FormPatch formPatch})` | Same as `BlockFormModel.patchFormFields()` for a standalone `Task` form. |

### Complete Trigger Example (`Supplier26aButtons`)

```dart
Future<void> _patchFormFields26a() async {
  FlutterArtist.codeFlowLogger.addMethodCall(
    ownerClassInstance: this,
    currentStackTrace: StackTrace.current,
    parameters: null,
  );
  Supplier26aFormModel formModel = block.formModel as Supplier26aFormModel;
  Supplier26aFormPatch formPatch = Supplier26aFormPatch.defaultForTest();
  await formModel.patchFormFields(formPatch: formPatch);
}
```