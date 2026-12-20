# FlutterArtist - FilterPanel & Change Hooks Usage Guide

> See also: [350ms Text Debounce, OverlayX & Keyboard Coordination](field_change_debounce_readme.md).

## 1. Why Field-Level `onChanged` Is Forbidden in `FilterPanel`

`_FieldOnChangedGuard` inspects every mounted `FormBuilderField` inside a `FilterPanel` and rejects non-null `onChanged`, `onSubmitted`, and `onEditingComplete` callbacks (locking the view behind an error banner; Hot Reload via `reassemble()` restores it for quick verification).

Declare filter fields declaratively with **no callbacks**, and handle reactions centrally inside `FilterModel`:

- `onPlainTildeCriterionChanged(...)` -> `Future<OnChangeDirective>`
- `onOptTildeCriterionChanged(...)` -> `Future<OnChangeDirective>`

## 2. Actual Execution Timeline

```text
Debounce (350ms for TextField / 0ms for discrete)
  -> Stage 1 (_XShelfFilterPanelChange: update Draft + cascades)
  -> Stage 2 (Model hook: onPlainTildeCriterionChanged / onOptTildeCriterionChanged)
  -> Stage 3 (Apply policy if continueDefault && applyPolicy == instant)
```

## 3. Anti-Patterns

- Attaching `onChanged`, `onSubmitted`, or `onEditingComplete` directly to widgets inside `FilterPanel`.
- Querying a `Block` or `Scalar` belonging to another `FilterModel`.
- Calling `block.query()` from a manual Search button while a 350ms text debounce is still pending (prefer `filterModel.query()` / `filterModel.queryAll()` with `filterPatch: null` so the pending text snapshot is flushed first).
- Calling `await queryAll()` inside a hook while also returning `OnChangeDirective.continueDefault` in `instant` mode (return `OnChangeDirective.stopDefault` instead).

## 4. Recommended Patterns

- **Declarative widgets:** Omit `onChanged` on `FaFormBuilderTextField`, `FaFormBuilderRadioGroup`, dropdowns, and LOV fields.
- **Instant filtering:** Set `FilterModelConfig(applyPolicy: FilterApplyPolicy.instant, instantQueryMethod: InstantQueryMethod.queryAll)`.
- **Custom guard / targeted query:** Override `onPlainTildeCriterionChanged` or `onOptTildeCriterionChanged` and return `OnChangeDirective.stopDefault` when handling queries manually.
- **Explicit / manual search:** Keep `FilterApplyPolicy.explicit` (default) and trigger `await filterModel.queryAll()` from the Search button.