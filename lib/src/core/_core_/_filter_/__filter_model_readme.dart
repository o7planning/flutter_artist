// =============================================================================
// FILTER MODEL ARCHITECTURE & CRITERION TAXONOMY (DESIGN SPECIFICATION)
// =============================================================================
//
// NOTE: This documentation-only file captures the unified architectural design
// for FilterModel criterion definitions, tilde-suffixed condition schemas,
// data loading, parent-child cascading, Draft vs. Committed snapshot realms,
// FilterPatch initialization/querying, and UI widget contracts across Plain
// criteria (Single, Multi, and Range), Managed-Option criteria, and
// Lookup-Option criteria (LOV & Autocomplete).
//
// =============================================================================
// 1. CORE ARCHITECTURAL PRINCIPLE: THE TWO-BRANCH TAXONOMY
// =============================================================================
//
// Every FilterModel divides its declared criteria (FilterCriterionDef) into two
// mutually exclusive architectural branches based on two fundamental criteria:
//   (A) Whether the criterion is backed by a selectable option domain.
//   (B) Whether the criterion participates in a parent-child cascade hierarchy.
//
// -----------------------------------------------------------------------------
// BRANCH 1: PLAIN CRITERIA (PlainFilterCriterionDef)
// -----------------------------------------------------------------------------
// Essence:
//   Standalone, value-only criteria that do NOT select from a dynamic option
//   dataset (`XData` / `LovModel`) and do NOT participate in parent-child
//   cascading dependencies.
//
// Three Cardinality Variants:
//   1A. Single-Value (`PlainFilterCriterionDef<V>(...)`):
//       - Runtime model: `PlainSvTildeFilterCriterionModel<V>` (holds `V?`).
//       - Scalar primitives (`String`, `int`, `double`, `bool`) serialize
//         directly without `toFieldValue`.
//       - Custom single-value objects (`DateTime`, `num`, `Color`, `Enum`)
//         convert via `toFieldValue: (V? raw) => SimpleVal`.
//       - Paired with unary or binary scalar operators (`equalTo`, `contains`,
//         `greaterThan`, `isNull`, etc.).
//
//   1B. Multi-Value Collection (`PlainFilterCriterionDef<V>.multi(...)`):
//       - Runtime model: `PlainMvTildeFilterCriterionModel<V>` (holds `List<V>?`).
//       - Generic `<V>` represents the ELEMENT type (symmetric with
//         `ManagedOptFilterCriterionDef.multiSelection`).
//       - Primitive element types (`String`, `int`, `double`, `bool`) require no
//         converter; complex element types (`DateTime`, `Enum`, DTOs) use
//         element-level `toFieldValue: (V? item) => SimpleVal`.
//       - Paired with collection operators (`FilterOperator.inCollection`,
//         `FilterOperator.notInCollection`).
//
//   1C. Two-Endpoint Range (`PlainFilterCriterionDef<V>.range(...)`):
//       - Runtime model: `PlainSvTildeFilterCriterionModel<V>` (holds `V?`).
//       - Designed for range value objects (`DateTimeRange`, `RangeValues`).
//       - Requires `toRangeFieldValue: (V? range) => SimpleRangeVal?` returning
//         a two-endpoint `[start, end]` wrapper (`SimpleRangeVal.ofString`,
//         `SimpleRangeVal.ofInt`, or `SimpleRangeVal.ofDouble`).
//       - Paired with range operators (`FilterOperator.between`,
//         `FilterOperator.notBetween`).
//
// Characteristics:
//   1. No option dataset (`XData` does NOT exist).
//   2. Flat structure: No `parent`, no `children`, no cascade reset when other
//      criteria change.
//   3. Initial defaults and programmatic overrides are both expressed via
//      [FilterPatch] (`buildDefaultFilterPatch()` & `query(filterPatch: ...)`),
//      resolved per criterion via `extractPatchValueForPlainTildeCriterion`.
//   4. Simple equality check: Dirty state is determined via standard value
//      equality (`ComparisonUtils`).
//
// Corresponding FilterModel Methods:
//   - `buildDefaultFilterPatch()` -> `FilterPatch?`
//   - `extractPatchValueForPlainTildeCriterion(...)` -> `Future<PlainValueWrap>`
//
// -----------------------------------------------------------------------------
// BRANCH 2: OPTION-BACKED CRITERIA (OptFilterCriterionDef)
// -----------------------------------------------------------------------------
// Essence:
//   Selection-based criteria backed by a selectable domain (single or
//   multi-selection) that CAN form parent-child cascade trees (`children`).
//
// Why per-criterion sequential extraction is mandatory here:
//   1. Sequential dependency: A child criterion (e.g., `department~`) cannot
//      resolve or load its options until its parent criterion (e.g., `company~`)
//      has been resolved first.
//   2. Dataset-assisted transformation & remote lookup: Extracting a default or
//      patched value may require inspecting the loaded `XData` (for ManagedOpt)
//      or calling a REST API by code/ID (for LookupOpt).
//
// Sub-classifications within `OptFilterCriterionDef`:
//
//   2A. Managed-Option Criteria (`ManagedOptFilterCriterionDef`) — Real `XData`
//       - Backed by a finite/preloaded in-memory `XData` (`ListXData`,
//         `TreeXData`) owned and loaded directly by `FilterModel` during
//         `_startNewFilterActivity()`.
//       - Supports `DefaultSettingPolicy` (`onInitialOnly`, `onEveryLoad`)
//         per tilde suffix via `TildeCriterionConfig`.
//       - Triggers `performLoadManagedOptTildeCriterionXData(...)` on `FilterModel`.
//
//   2B. Lookup-Option Criteria (`LookupOptFilterCriterionDef`) — External Lookup
//       - Backed by an external searchable/filterable lookup mechanism such as
//         a dedicated `LovModel` (with its own `FilterModel`, `Pageable`
//         pagination, and `performQuery()`) or an on-demand Autocomplete query.
//       - Designed for large, searchable, or paginated datasets where preloading
//         all options into `FilterModel` is impractical.
//       - Does NOT call `performLoadManagedOptTildeCriterionXData(...)` on
//         `FilterModel` (avoids duplicating query logic).
//       - Uses lightweight ID-based comparison (`isSameValueOrList`) inside
//         `FilterModel` so that changing the selected item(s) automatically
//         triggers cascade invalidation/reset on any child criteria.
//
// Mixed Cascade Trees Supported Seamlessly:
//   Because both `ManagedOptFilterCriterionDef` and `LookupOptFilterCriterionDef`
//   inherit from `OptFilterCriterionDef`, any combination of parent -> child works:
//     - Dropdown (`ManagedOpt`) -> Dropdown (`ManagedOpt`)
//     - LOV / Autocomplete (`LookupOpt`) -> Dropdown (`ManagedOpt`)
//     - LOV / Autocomplete (`LookupOpt`) -> LOV / Autocomplete (`LookupOpt`)
//     - Dropdown (`ManagedOpt`) -> LOV / Autocomplete (`LookupOpt`)
//
// Corresponding FilterModel Methods (Per-Criterion / Top-Down Cascade):
//   - Dataset Loading (Called ONLY for `ManagedOptFilterCriterionDef`):
//       * `performLoadManagedOptTildeCriterionXData(...)` -> `Future<XData?>`
//   - Default & Patch Resolution (Called for ALL `OptFilterCriterionDef`: ManagedOpt & LookupOpt):
//     Note: `optTildeCriterionXData` is non-null for `ManagedOptFilterCriterionDef`
//           and `null` for `LookupOptFilterCriterionDef`.
//       * `buildDefaultFilterPatch()` -> `FilterPatch?`
//       * `extractPatchValueForOptTildeCriterion(...)` -> `Future<OptValueWrap>`
//
// =============================================================================
// 2. TILDE CRITERION SCHEMA (`~` SUFFIX) & CONDITION TREE
// =============================================================================
//
// Unlike FormModel (where each property maps 1-to-1 to an entity field), a
// single logical filter criterion (`criterionBaseName`, e.g., `price` or
// `createdDate`) often needs to appear multiple times in a query (e.g., lower
// and upper range bounds, or across separate `OR` branches).
//
// FilterModelStructure decouples schema definition into two layers:
//
//   1. `FilterCriteriaStructure` (Data & Domain Definitions):
//        - Declares `plainCriterionDefs` and `optCriterionDefs` once using
//          their `criterionBaseName` and backend `fieldName`.
//        - Converts non-simple value types to backend-serializable primitives
//          via `toFieldValue` (`SimpleValConverter`) or `toRangeFieldValue`
//          (`SimpleRangeValConverter`).
//
//   2. `FilterConditionStructure` (Boolean Expression Tree):
//        - Composes `FilterConditionDef.simple(...)` and nested
//          `FilterConditionDef.group(...)` nodes with `FilterConnector` (`and`/`or`).
//        - References criteria using `tildeCriterionName` (`<baseName>~<suffix>`,
//          such as `price~min`, `price~max`, or `category~`).
//        - Automatically instantiates a `TildeFilterCriterionModel` for each
//          referenced tilde suffix and links parent-child option cascades via
//          `TildeCriterionConfig.parentMatchSuffix`.
//
// =============================================================================
// 3. DUAL-REALM SNAPSHOT ARCHITECTURE (DRAFT VS. COMMITTED) & PATCHING
// =============================================================================
//
// FilterModel isolates live UI edits from active dataset queries using two
// immutable `FilterCriteriaSnapshot<FILTER_CRITERIA>` realms:
//
//   1. Draft Realm (`draftFilterCriteria`, `draftDataState`):
//        - Updated immediately as the user interacts with `FilterPanel` controls.
//        - Tracks uncommitted edits (`hasUncommittedCriteriaChanges`,
//          `hasUncommittedChanges`) without invalidating bound `Block`s,
//          `Scalar`s, or `LovModel`s until applied.
//
//   2. Committed / Applied Realm (`committedFilterCriteria`, `committedDataState`):
//        - Holds the authoritative `FILTER_CRITERIA` snapshot consumed by all
//          bound `Block`s, `Scalar`s, and `LovModel`s during `performQuery()`.
//        - Updating the committed snapshot automatically marks bound `Block`s
//          and `Scalar`s as stale (`BlockLoadedStateStaleReasonFilterChanged` /
//          `ScalarLoadedStateStaleReasonFilterChanged`).
//
// Synchronization Policies & Directives:
//   - `FilterApplyPolicy`:
//       * `instant`: Every `FilterPanel` change auto-commits Draft -> Committed.
//       * `deferred` / manual: Draft changes wait for an explicit query/apply
//         action or can be rolled back via `discardDraftToCommitted()`.
//   - `FilterSyncDirective` (passed to `block.query()`, `scalar.query()`, `lovModel.query()`):
//       * `useCommitted`: Query using the existing committed snapshot.
//       * `forceCommitDraft`: Mirror Draft -> Committed unconditionally.
//       * `commitDraftIfValid`: Commit Draft only when `draftDataState.isLoaded`.
//       * `discardDraftToCommitted`: Revert Draft and UI controls back to Committed.
//   - Default & Programmatic `FilterPatch` (`MapFilterPatch` or custom `FilterPatch` subclass):
//       * On first initialization, `buildDefaultFilterPatch()` establishes the
//         baseline default values; any explicit `filterPatch` passed to
//         `filterModel.query()`, `filterModel.queryAll()`, `block.query()`,
//         `scalar.query()`, or `lovModel.query()` overrides only the criteria it
//
