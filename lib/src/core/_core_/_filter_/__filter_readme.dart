//*** /__filter_readme.dart  ***//
// =============================================================================
// FILTER MODEL ARCHITECTURE & CRITERION TAXONOMY (DESIGN SPECIFICATION)
// =============================================================================
//
// NOTE: This documentation-only file captures the unified architectural design
// for FilterModel criterion definitions, tilde-suffixed condition schemas,
// data loading, parent-child cascading, Draft vs. Committed snapshot realms,
// FilterPatch initialization/querying, and UI widget contracts across Plain
// criteria, Managed-Option criteria, and Lookup-Option criteria (LOV &
// Autocomplete).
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
//   list and do NOT participate in parent-child cascading dependencies.
//
// Examples:
//   - Scalar primitives: `String` (search text), `int`, `double` (price bounds),
//     `bool` (active flags), `DateTime` (date ranges)
//   - Custom value objects convertible to simple query values via `toFieldValue`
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
//          via `toFieldValue` (`SimpleValConverter`).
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
//         specifies and auto-commits to the Committed realm.
//       * Both `PlainValueWrap` and `OptValueWrap` are non-null tri-state wrappers
//         supporting set (`of` / `single` / `multi`), conditional set (`useIfNotNull`),
//         and explicit ignore (`ignore()`).
//
// Criteria Output & Equality (`FilterCriteria`):
//   - `createNewFilterCriteria(tildeCriteriaMap: ...)` builds the strongly-typed
//     `FILTER_CRITERIA` object passed to `performQuery()`.
//   - `FilterCriteria` implements value equality (`==` / `hashCode`) based on
//     its canonical `fieldBasedJSON` representation so bound models accurately
//     detect whether criteria actually changed.
//
// =============================================================================
// 4. STRICT 1-TO-1 UI WIDGET CONTRACT & MULTI-FILTERPANEL CONSISTENCY
// =============================================================================
//
// 4.1. CriterionDef-to-Widget Mapping Contract:
//   Each `FilterCriterionDef` subtype declares a single, unambiguous data-sourcing
//   strategy and MUST be bound to its corresponding UI widget family using
//   `tildeCriterionName` as the field key:
//
//     - `PlainFilterCriterionDef`
//         -> Standard value inputs: `FormBuilderTextField`, `FormBuilderCheckbox`,
//            `FormBuilderSwitch`, `FormBuilderDateTimePicker`, etc.
//
//     - `ManagedOptFilterCriterionDef` (XData-backed)
//         -> Preloaded option widgets: `FaFormBuilderDropdown`,
//            `FaFormBuilderMultiDropdown`, `FaFormBuilderTreeDropdown`,
//            `FaFormBuilderRadioGroup`, `FaFormBuilderCheckboxGroup`, etc.
//
//     - `LookupOptFilterCriterionDef` (LovModel / Search-backed)
//         -> On-demand lookup widgets: `FaFormBuilderLovField`,
//            `FaFormBuilderAutocomplete`, etc.
//
//   Fail-Fast Guard:
//     When a UI filter control mounts and binds to `FilterModel`, it validates
//     the declared `FilterCriterionDef` type in `FilterModelStructure`. Binding
//     an incompatible widget (e.g., attaching a Dropdown to a
//     `LookupOptFilterCriterionDef` or a LOV field to a
//     `ManagedOptFilterCriterionDef`) throws a `DevError` / `AppFatalError`
//     immediately at mount time.
//
// 4.2. Multi-FilterPanel Consistency Rule (`FilterPanel1` vs. `FilterPanel2`):
//   A single `FilterModel` may be rendered across multiple `FilterPanel` views
//   (e.g., a quick inline filter bar and an advanced search drawer).
//
//   FORBIDDEN (Split-Brain Source Conflict):
//     Do NOT bind incompatible widget families to the same `tildeCriterionName`
//     across different panels of the same `FilterModel` — for example, rendering
//     `company~` as a LOV field in `FilterPanel1` while rendering `company~` as
//     a Dropdown in `FilterPanel2`.
//
//   RECOMMENDED (Single Data Strategy, Flexible Presentation):
//     Keep the `FilterCriterionDef` strategy fixed on `FilterModel`, and adapt
//     the UI presentation per `FilterPanel` within that same widget family:
//       - If `company` is `LookupOptFilterCriterionDef` (backed by `CompanyLovModel`):
//           * `FilterPanel1` (compact toolbar): `FaFormBuilderLovField` opening
//             a lightweight `DefaultListLovView`.
//           * `FilterPanel2` (advanced drawer): `FaFormBuilderLovField` opening
//             a detailed multi-column `DefaultTableLovView`.
//           -> Both panels share the exact same `LovModel` and cascade state.
//       - If `company` is `ManagedOptFilterCriterionDef` (backed by `XData`):
//           * `FilterPanel1`: `FaFormBuilderDropdown`.
//           * `FilterPanel2`: `FaFormBuilderRadioGroup` or visual selector.
//           -> Both panels read from the exact same `FilterModel`-managed `XData`.
//
// =============================================================================
// 5. ROLE OF REAL XDATA VS. ID-BASED COMPARISON IN FILTER LIFECYCLE
// =============================================================================
//
// During `_startNewFilterActivity()`, `FilterModel` walks `optCriterionDefs`
// from root nodes down to leaf nodes:
//
//   1. If `criterionDef` is `ManagedOptFilterCriterionDef`:
//        -> Loads real `XData` via `performLoadManagedOptTildeCriterionXData(...)`.
//        -> Resolves/validates selected items against `XData` (`addOrphan: false`,
//           `clearOrphanItems: true` so stale/unavailable filter items are pruned).
//        -> Uses `XData.isSame(...)` / `isSameItemOrItemList(...)` to detect
//           whether the selection changed; if changed, clears all descendant
//           values and resets descendant `XData` to `null` before reloading them.
//
//   2. If `criterionDef` is `LookupOptFilterCriterionDef`:
//        -> Skips `performLoadManagedOptTildeCriterionXData(...)`.
//        -> Uses ID-based comparison (comparing `Identifiable.id` for single-select
//           or ID sets for multi-select) to detect value changes.
//        -> If the selected item(s) changed, cascades `null` down to all
//           children and passes `parentOptTildeCriterionValue` into child loaders
//           (e.g., reloading a child `Department` dropdown when parent `Company`
//           LOV changes).
//
// =============================================================================
// 6. SUMMARY COMPARISON TABLE
// =============================================================================
//
// +-----------------------+-------------------------+---------------------------+---------------------------+
// | Aspect                | PlainFilterCriterionDef | ManagedOptFilterCriterion | LookupOptFilterCriterion  |
// +-----------------------+-------------------------+---------------------------+---------------------------+
// | Parent Class          | FilterCriterionDef      | OptFilterCriterionDef     | OptFilterCriterionDef     |
// | Option Domain         | None                    | Preloaded / Finite        | Searchable / Paginated    |
// | UI Widget Family      | Text, Date, Bool, etc.  | Dropdown, MultiDropdown,  | LOV Field,                |
// |                       |                         | TreeDropdown, RadioGroup  | Autocomplete              |
// | XData Backing         | None                    | Real XData (List/Tree)    | None (ID-based check)     |
// | Parent/Child Cascade  | No                      | Yes                       | Yes                       |
// | Default & Patch Input | FilterPatch             | FilterPatch               | FilterPatch               |
// | Value Resolution      | `Future<PlainValueWrap>`| `Future<OptValueWrap>`    | `Future<OptValueWrap>`    |
// | Loads XData in Filter?| No                      | Yes                       | No (delegated to UI/LOV)  |
// | Orphan Item Policy    | N/A                     | Pruned (`addOrphan: false`)| N/A (on-demand lookup)   |
// +-----------------------+-------------------------+---------------------------+---------------------------+