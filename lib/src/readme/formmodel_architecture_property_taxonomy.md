# FormModel Architecture & Property Taxonomy

> **Note:** This document captures the unified architectural design for `FormModel` property definitions, data loading, parent-child cascading, `FormPatch` initialization/patching, UI widget contracts, on-changed hooks, 350ms `TextField` debouncing, `OverlayX` cutout shields, and flush/concurrency rules.
>
> See also: [350ms Text Debounce, OverlayX & Keyboard Coordination](field_change_debounce_readme.md).

## 1. Core Architectural Principle: The Two-Branch Taxonomy

- **Plain Properties (`PlainFormPropDef`):** Standalone value fields with no `XData` and no cascade.
  - `BlockFormModel`: `extractPlainPropValuesFromItemDetail`, `buildDefaultCreationFormPatch`, `extractPatchValueForPlainProp` -> `Future<PlainValueWrap>`.
  - `WorkNodeFormModel`: `extractPlainPropValuesFromInitData`, `extractPatchValueForPlainProp` -> `Future<PlainValueWrap>`.
- **Option-Backed Properties (`OptFormPropDef`):**
  - `ManagedOptFormPropDef`: Real `XData`, `reloadCondition` (`ifCriteriaChanged`, `ifItemIdChanged`, `never`), `performLoadManagedOptPropXData` -> `Future<XData?>`.
  - `LookupOptFormPropDef`: External lookup (LOV / Autocomplete), virtual ID-based cascade comparison.
  - Value extraction hooks (`extractOptPropValueFromItemDetail` / `extractOptPropValueFromInitData` -> `OptValueWrap`; `extractPatchValueForOptProp` -> `Future<OptValueWrap>`).

## 2. Strict 1-to-1 UI Widget Contract & Multi-FormView Consistency

- `PlainFormPropDef` -> text/date/boolean/file `FormBuilderField` widgets.
- `ManagedOptFormPropDef` -> preloaded option widgets (`FaFormBuilderDropdown`, `FaFormBuilderMultiDropdown`, `FaFormBuilderTreeDropdown`, `FaFormBuilderRadioGroup`, `FaFormBuilderCheckboxGroup`).
- `LookupOptFormPropDef` -> on-demand lookup widgets (`FormBuilderLovField`, `FaFormBuilderAutocomplete`).
- Multi-view rule: Keep the `FormPropDef` strategy consistent across all `FormView` instances bound to the same `FormModel`.

## 3. Role of Real `XData` vs. Virtual ID Comparison

- `ManagedOptFormPropDef` loads `XData`, resolves orphan items, and checks changes via `XData`.
- `LookupOptFormPropDef` skips `XData` loading in `FormModel` and uses ID-based comparison to cascade resets down to children.

## 4. Summary Comparison Table

| Aspect | `PlainFormPropDef` | `ManagedOptFormPropDef` | `LookupOptFormPropDef` |
| :--- | :--- | :--- | :--- |
| Parent Class | `FormPropDef` | `OptFormPropDef` | `OptFormPropDef` |
| Option Domain | None | Preloaded / Finite | Searchable / Paginated |
| `XData` Backing | None | Real `XData` | None (ID-based check) |
| Parent/Child Cascade | No | Yes | Yes |
| Orphan Item Support | N/A | Yes (via `XData`) | N/A |

## 5. On-Changed Hooks, Debounce, Overlay-X & Keyboard Coordination

- `_FieldOnChangedGuard` blocks `onChanged`, `onSubmitted`, and `onEditingComplete` on form fields (`reassemble()` restores the form on Hot Reload).
- Handle reactions in `BaseFormModel.onPlainPropChanged(...)` and `BaseFormModel.onOptPropChanged(...)`.
- Editable `TextField`s use a 1-slot 350ms debounce behind `OverlayX`; discrete fields merge any pending text snapshot, seal the cutout, and run immediately.
- `BlockFormModel.saveForm()`, `Task.submit()`, `Prozess.submitViewingStage()`, and async `Prozess.moveTo*Stage()` (`Future<bool>`) flush pending text debounces before proceeding.
- `patchFormFields()` tracks only mutated plain/option properties (including cascaded resets) and reconciles queued debounce snapshots selectively.
- `FlutterArtist.isActionLocked` guards mutations/navigation while `checkFormEnable()` and `_checkBeforePatchFormFields()` stay on `executor.isBusy`.