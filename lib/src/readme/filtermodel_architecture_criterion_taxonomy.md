# FilterModel Architecture & Criterion Taxonomy

> **Note:** This document captures the unified architectural design for `FilterModel` criterion definitions, tilde-suffixed condition schemas, data loading, parent-child cascading, Draft vs. Committed snapshot realms, `FilterPatch` initialization/querying, hooks, debounce/overlay rules, and UI widget contracts.
>
> See also: [350ms Text Debounce, OverlayX & Keyboard Coordination](field_change_debounce_readme.md).

## 1. Core Architectural Principle: The Two-Branch Taxonomy

Every `FilterModel` divides its declared criteria (`FilterCriterionDef`) into two mutually exclusive architectural branches:

### Branch 1: Plain Criteria (`PlainFilterCriterionDef`)

Standalone, value-only criteria that do NOT select from a dynamic option dataset (`XData` / `LovModel`) and do NOT participate in parent-child cascading dependencies.

- **Single-Value (`PlainFilterCriterionDef<V>(...)`):** `PlainSvTildeFilterCriterionModel<V>` (`V?`), optional `toFieldValue`.
- **Multi-Value Collection (`PlainFilterCriterionDef<V>.multi(...)`):** `PlainMvTildeFilterCriterionModel<V>` (`List<V>?`), element-level `toFieldValue`.
- **Two-Endpoint Range (`PlainFilterCriterionDef<V>.range(...)`):** `PlainSvTildeFilterCriterionModel<V>` (`V?`), requires `toRangeFieldValue`.

### Branch 2: Option-Backed Criteria (`OptFilterCriterionDef`)

Selection-based criteria supporting single/multi selection and parent-child cascade trees:

- **Managed-Option (`ManagedOptFilterCriterionDef`):** Real `XData`, supports `DefaultSettingPolicy` (`onInitialOnly`, `onEveryLoad`), calls `performLoadManagedOptTildeCriterionXData(...)`.
- **Lookup-Option (`LookupOptFilterCriterionDef`):** External lookup (LOV / Autocomplete), virtual ID-based cascade comparison.

## 2. Tilde Criterion Schema (`~` Suffix) & Condition Tree

- `FilterCriteriaStructure`: Declares `plainCriterionDefs` and `optCriterionDefs` once with `criterionBaseName`, `fieldName`, and converters.
- `FilterConditionStructure`: Builds the Boolean expression tree (`AND` / `OR`) referencing `tildeCriterionName` (`<baseName>~<suffix>`).

## 3. Dual-Realm Snapshot Architecture (Draft vs. Committed) & Patching

1. **Draft Realm (`draftFilterCriteria`, `draftDataState`):** Reflects workspace changes after Stage 1 without immediately invalidating bound consumers.
2. **Committed Realm (`committedFilterCriteria`, `committedDataState`):** Authoritative snapshot consumed by bound `Block`s, `Scalar`s, and `LovModel`s.

- **`FilterApplyPolicy`:**
  - `instant`: After Stage 1 and Stage 2 return `OnChangeDirective.continueDefault`, commits Draft -> Committed and runs `query()` or `queryAll()` per `InstantQueryMethod`.
  - `explicit` (default): Keeps Draft isolated until explicit query/apply or rollback via `discardDraftToCommitted()`.
- **`FilterSyncDirective`:** `useCommitted`, `forceCommitDraft`, `commitDraftIfValid`, `discardDraftToCommitted`.
- **Rollback Caveat:** `discardDraftToCommitted()` restores criterion values directly from `_committedFilterCriteriaSnapshot.filterCriteriaMap` without re-running cascade diffs against stale `_tempCurrentXData` (and does not automatically reload dependent `ManagedOpt` `XData` option lists).

## 4. FilterPanel Change Cycle, Hooks, Debounce & Overlay-X

- `_FieldOnChangedGuard` rejects widget-level `onChanged`, `onSubmitted`, and `onEditingComplete` callbacks.
- Handle reactions in `onPlainTildeCriterionChanged(...)` and `onOptTildeCriterionChanged(...)` returning `Future<OnChangeDirective>`.
- Editable `TextField`s use a 1-slot 350ms debounce behind an `OverlayX` cutout shield (`AppConfiguration.overlayCursorConfig`).
- `FlutterArtist.isQueryLocked` blocks standalone queries during filter debounce outside an active hook cycle; `FlutterArtist.isActionLocked` blocks mutations/navigation whenever `executor.isBusy`, `isFieldChangeCycleActive`, or any debounce is pending.