# FormModelSnapshot

`FormModelSnapshot` is the single read-only entry point for inspecting a `FormModel`'s property values, managed option datasets (`XData`), and metadata (`formMode`, `isDirty`).

By removing direct mutable property getters (such as `getPropValue()` and `findOptFormProp()`) from `BaseFormModel` and routing all reads through `FormModelSnapshot`, `flutter_artist` guarantees **point-in-time consistency** across synchronous UI builds and asynchronous lifecycle hooks.

---

## 1. Why `FormModelSnapshot` Matters

Previously, calling `formModel.getPropValue('country')` looked simple, but it hid a subtle concurrency bug once `flutter_artist` introduced **350ms debounced text input** and **non-blocking `OverlayX` shields**:

1. **Stale & Torn Reads Across `await` Boundaries:**
   While an async hook (`onPlainPropChanged` or `onOptPropChanged`) awaits an API call, the user may keep typing in another field. Reading a live getter after `await` can mix old values from $t_0$ with new values from $t_2$ (for example, computing `total = qty * price` with a stale `qty` and a newer `price`).
2. **Ambiguity Between *Committed*, *Temp*, and *Instant* State:**
   During cascade loading, `FormModelStructure` operates in temporary mode (`isTempMode`) to ensure rollback safety on errors. Direct getters forced developers to guess which timeline they were reading from.
3. **Accidental Backdoors via Mutable Models:**
   Public `find*` methods returning raw `FormPropModel` instances bypassed the read-only contract and exposed mutable internal state (`_currentValue`, `_currentXData`).
4. **Testability & Debugging:**
   Hooks that accept a `FormModelSnapshot` parameter are pure with respect to their inputs—you can unit test complex cross-field calculations with a lightweight snapshot without bootstrapping a full `FormModel` and `FormBuilderState`.

---

## 2. Two Implementations, One Interface

`FormModelSnapshot` is declared as an `abstract interface class` with two internal implementations:

| Implementation | Where It Is Used | Behavior |
| --- | --- | --- |
| `_LiveFormModelSnapshot` | `formModel.snapshot` (synchronous reads in `build()`) | Zero-allocation delegating view backed directly by `FormModelStructure`. |
| `_CapturedFormModelSnapshot` | `snapshotAtChange` parameter in `onPlainPropChanged` / `onOptPropChanged` | Immutable point-in-time copy backed by `Map.unmodifiable`. Safe across `await` boundaries. |

Consumers only ever interact with the `FormModelSnapshot` interface—there is no ambiguity about which API to call.

---

## 3. API Reference

```dart
abstract interface class FormModelSnapshot {
  FormMode get formMode;
  bool get isDirty;

  V? getPropValue<V>(String propName);
  X? getManagedOptPropXData<X>(String propName);

  /// Returns the raw option dataset (`XData.data`) for [managedOptPropName], or `null`.
  dynamic getManagedOptPropData(String managedOptPropName);

  /// Typed convenience helper for dropdown/list widgets on `FormView`.
  List<T> getManagedOptPropItems<T>(String managedOptPropName);

  bool hasValue(String propName);
}
```

---

## 4. Usage Examples

### A. Inside `FormView.build()` (Synchronous, Zero-Allocation)

Use `formModel.snapshot` for UI rendering. For dropdowns and selection widgets, prefer the typed `getManagedOptPropItems<T>()` helper:

```dart
FaFormBuilderDropdown<SupplierTypeInfo>(
  name: 'supplierType',
  labelText: 'Supplier Type',
  items: formModel.snapshot.getManagedOptPropItems<SupplierTypeInfo>(
    'supplierType',
  ),
  getItemText: (item) => item.name,
  validator: FormBuilderValidators.compose([
    FormBuilderValidators.required(),
  ]),
)
```

### B. Inside Async Change Hooks (`snapshotAtChange`)

Always read cross-field values from `snapshotAtChange` inside `onPlainPropChanged` and `onOptPropChanged`. Even if the user continues typing while you `await`, `snapshotAtChange` remains internally consistent:

```dart
@override
Future<OnChangeDirective> onPlainPropChanged({
  required String propName,
  required dynamic oldValue,
  required dynamic newValue,
  required FormModelSnapshot snapshotAtChange,
}) async {
  if (propName == 'qty' || propName == 'price') {
    final int qty = snapshotAtChange.getPropValue<int>('qty') ?? 0;
    final double price = snapshotAtChange.getPropValue<double>('price') ?? 0.0;
    final double total = qty * price;

    await patchFormFields(
      formPatch: MapFormPatch.fromValues({'total': total}),
    );
  }
  return OnChangeDirective.continueDefault;
}
```

> **Note:** Always update derived properties through `patchFormFields()` so cascade dependencies, echo-back locks, and `Executor` ordering remain intact.