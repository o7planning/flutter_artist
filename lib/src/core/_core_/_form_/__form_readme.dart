// =============================================================================
// FORM MODEL ARCHITECTURE & PROPERTY TAXONOMY (DESIGN SPECIFICATION)
// =============================================================================
//
// NOTE: This documentation-only file captures the unified architectural design
// for FormModel property definitions, data loading, parent-child cascading,
// FormPatch initialization/patching, and UI widget contracts across Plain
// properties, Managed-Option properties, and Lookup-Option properties (LOV &
// Autocomplete).
//
// =============================================================================
// 1. CORE ARCHITECTURAL PRINCIPLE: THE TWO-BRANCH TAXONOMY
// =============================================================================
//
// Every FormModel divides its declared fields (FormPropDef) into two mutually
// exclusive architectural branches based on two fundamental criteria:
//   (A) Whether the property is backed by a selectable option domain.
//   (B) Whether the property participates in a parent-child cascade hierarchy.
//
// -----------------------------------------------------------------------------
// BRANCH 1: PLAIN PROPERTIES (PlainFormPropDef)
// -----------------------------------------------------------------------------
// Essence:
//   Standalone, value-only properties that do NOT select from a dynamic option
//   list and do NOT participate in parent-child cascading dependencies.
//
// Examples:
//   - Scalar primitives: `int`, `double`, `String`, `bool`, `DateTime`
//   - Raw files / binary attachments: `XFile`, `List<XFile>`
//   - Static or arbitrary value objects with no option lookup lifecycle
//
// Characteristics:
//   1. No option dataset (`XData` does NOT exist).
//   2. Flat structure: No `parent`, no `children`, no cascade reset when other
//      fields change.
//   3. Batch baseline extraction in edit/compose mode via `Map<String, dynamic>`,
//      and per-property patch resolution via `extractPatchValueForPlainProp`.
//   4. Simple equality check: Dirty state is determined via standard value
//      equality (`ComparisonUtils`).
//
// Corresponding FormModel Methods:
//   - BlockFormModel:
//       * `extractPlainPropValuesFromItemDetail(...)` -> `Map<String, dynamic>?`
//       * `buildDefaultCreationFormPatch(...)`        -> `FormPatch?`
//       * `extractPatchValueForPlainProp(...)`        -> `PlainValueWrap`
//   - WorkNodeFormModel (StageFormModel / TaskFormModel):
//       * `extractPlainPropValuesFromInitData(...)`   -> `Map<String, dynamic>?`
//       * `extractPatchValueForPlainProp(...)`        -> `PlainValueWrap`
//
// -----------------------------------------------------------------------------
// BRANCH 2: OPTION-BACKED PROPERTIES (OptFormPropDef)
// -----------------------------------------------------------------------------
// Essence:
//   Selection-based properties backed by a selectable domain (single or
//   multi-selection) that CAN form parent-child cascade trees (`children`).
//
// Why per-property sequential extraction is mandatory here:
//   1. Sequential dependency: A child property (e.g., `department`) cannot
//      resolve or load its options until its parent property (e.g., `company`)
//      has been resolved first.
//   2. Dataset-assisted transformation & orphan handling: Extracting an initial
//      or patched value may require inspecting the loaded dataset (e.g., mapping
//      a raw code/ID or flat `CompanyInfo` into a `ListXData` / `TreeXData` node
//      or preserving an inactive/orphan reference).
//
// Sub-classifications within `OptFormPropDef`:
//
//   2A. Managed-Option Properties (`ManagedOptFormPropDef`) — Real `XData`
//       - Backed by a finite/preloaded in-memory `XData` (`ListXData`,
//         `TreeXData`) owned and loaded directly by `FormModel` during
//         `_startNewFormActivity()`.
//       - Supports `reloadCondition` (`ifCriteriaChanged`, `ifItemIdChanged`)
//         and automatic orphan item injection.
//       - Triggers `performLoadManagedOptPropXData(...)` on `FormModel`.
//
//   2B. Lookup-Option Properties (`LookupOptFormPropDef`) — External Lookup / Virtual `XData`
//       - Backed by an external searchable/filterable lookup mechanism such as
//         a dedicated `LovModel` (with its own `FilterModel`, `Pageable`
//         pagination, and `performQuery()`) or an on-demand Autocomplete query.
//       - Designed for large, searchable, or paginated datasets where preloading
//         all options into `FormModel` is impractical.
//       - Does NOT call `performLoadManagedOptPropXData(...)` on `FormModel`
//         (avoids duplicating query logic).
//       - Uses lightweight ID-based comparison inside `FormModel` so that
//         changing the selected item(s) automatically triggers cascade
//         invalidation/reset on any child properties.
//
// Mixed Cascade Trees Supported Seamlessly:
//   Because both `ManagedOptFormPropDef` and `LookupOptFormPropDef` inherit
//   from `OptFormPropDef`, any combination of parent -> child works:
//     - Dropdown (`ManagedOpt`) -> Dropdown (`ManagedOpt`)
//     - LOV / Autocomplete (`LookupOpt`) -> Dropdown (`ManagedOpt`)
//     - LOV / Autocomplete (`LookupOpt`) -> LOV / Autocomplete (`LookupOpt`)
//     - Dropdown (`ManagedOpt`) -> LOV / Autocomplete (`LookupOpt`)
//
// Corresponding FormModel Methods (Per-Property / Top-Down Cascade):
//   - Dataset Loading (Called ONLY for `ManagedOptFormPropDef`):
//       * BlockFormModel:    `performLoadManagedOptPropXData(...)` -> `Future<XData?>`
//       * WorkNodeFormModel: `performLoadManagedOptPropXData(...)` -> `Future<XData?>`
//   - Value Extraction (Called for ALL `OptFormPropDef`: ManagedOpt & LookupOpt):
//     Note: `optPropXData` is non-null for `ManagedOptFormPropDef` and `null`
//           for `LookupOptFormPropDef`.
//       * BlockFormModel:
//           - `extractOptPropValueFromItemDetail(...)` -> `OptValueWrap?`
//           - `buildDefaultCreationFormPatch(...)`     -> `FormPatch?`
//           - `extractPatchValueForOptProp(...)`       -> `OptValueWrap?`
//       * WorkNodeFormModel (StageFormModel / TaskFormModel):
//           - `extractOptPropValueFromInitData(...)`   -> `OptValueWrap?`
//           - `extractPatchValueForOptProp(...)`       -> `OptValueWrap?`
//
// =============================================================================
// 2. STRICT 1-TO-1 UI WIDGET CONTRACT & MULTI-FORMVIEW CONSISTENCY
// =============================================================================
//
// 2.1. PropDef-to-Widget Mapping Contract:
//   Each `FormPropDef` subtype declares a single, unambiguous data-sourcing
//   strategy and MUST be bound to its corresponding UI field family:
//
//     - `PlainFormPropDef`
//         -> Standard value inputs: `FormBuilderTextField`, `FormBuilderCheckbox`,
//            `FormBuilderSwitch`, `FormBuilderDateTimePicker`, file pickers, etc.
//
//     - `ManagedOptFormPropDef` (XData-backed)
//         -> Preloaded option widgets: `FaFormBuilderDropdown`,
//            `FaFormBuilderMultiDropdown`, `FaFormBuilderTreeDropdown`,
//            `FaFormBuilderRadioGroup`, `FaFormBuilderCheckboxGroup`, etc.
//
//     - `LookupOptFormPropDef` (LovModel / Search-backed)
//         -> On-demand lookup widgets: `FaFormBuilderLovField`,
//            `FaFormBuilderAutocomplete`, etc.
//
//   Fail-Fast Guard:
//     When a UI form field mounts and binds to `FormModel`, it validates the
//     declared `FormPropDef` type in `FormModelStructure`. Binding an incompatible
//     widget (e.g., attaching a Dropdown to a `LookupOptFormPropDef` or a LOV
//     field to a `ManagedOptFormPropDef`) throws a `DevError` / `AppFatalError`
//     immediately so misconfigurations are caught at startup/mount time.
//
// 2.2. Multi-FormView Consistency Rule (`MyFormView1` vs. `MyFormView2`):
//   A single `FormModel` (e.g., `MyFormModel`) may be rendered simultaneously or
//   alternately across multiple `FormView` instances (e.g., `MyFormView1` inside
//   an `EndDrawer` and `MyFormView2` inside a `Dialog`).
//
//   FORBIDDEN (Split-Brain Source Conflict):
//     Do NOT bind incompatible field families to the same `propName` across
//     different views of the same `FormModel` — for example, rendering `company`
//     as a LOV field in `MyFormView1` while rendering `company` as a Dropdown in
//     `MyFormView2`. Doing so creates contradictory lifecycle expectations:
//     either `XData` is never loaded for the Dropdown, or two independent data
//     sources (`XData` vs. `LovModel`) diverge on orphan items and cascades.
//
//   RECOMMENDED (Single Data Strategy, Flexible Presentation):
//     Keep the `FormPropDef` strategy fixed on `FormModel`, and adapt the UI
//     presentation per `FormView` within that same widget family:
//       - If `company` is `LookupOptFormPropDef` (backed by `CompanyLovModel`):
//           * `MyFormView1` (compact EndDrawer): `FaFormBuilderLovField` opening
//             a lightweight `DefaultListLovView`.
//           * `MyFormView2` (spacious Dialog): `FaFormBuilderLovField` opening
//             a detailed multi-column `DefaultTableLovView`.
//           -> Both views share the exact same `LovModel` and cascade state.
//       - If `company` is `ManagedOptFormPropDef` (backed by `XData`):
//           * `MyFormView1`: `FaFormBuilderDropdown` (compact).
//           * `MyFormView2`: `FaFormBuilderRadioGroup` or visual selector.
//           -> Both views read from the exact same `FormModel`-managed `XData`.
//
// =============================================================================
// 3. ROLE OF REAL XDATA VS. VIRTUAL ID COMPARISON IN FORM LIFECYCLE
// =============================================================================
//
// During `_startNewFormActivity()`, `FormModel` walks `optPropDefs` from root
// nodes down to leaf nodes:
//
//   1. If `propDef` is `ManagedOptFormPropDef`:
//        -> Loads real `XData` via `performLoadManagedOptPropXData(...)`.
//        -> Resolves/validates selected items against `XData` (injecting orphan
//           items when editing historical records).
//        -> Uses `XData.isSame(...)` / `isSameItemOrItemList(...)` to detect
//           whether the value changed; if changed, clears all descendant values
//           and resets descendant `XData` to `null` before reloading them.
//
//   2. If `propDef` is `LookupOptFormPropDef`:
//        -> Skips `performLoadManagedOptPropXData(...)`.
//        -> Uses ID-based comparison (comparing `Identifiable.id` for single-select
//           or ID sets for multi-select) to detect value changes.
//        -> If the selected item(s) changed, cascades `null` down to all
//           children and passes `parentOptPropValue` into child loaders (e.g.,
//           reloading a child `Department` dropdown when parent `Company` LOV
//           changes).
//
// =============================================================================
// 4. SUMMARY COMPARISON TABLE
// =============================================================================
//
// +-----------------------+-----------------------+---------------------------+---------------------------+
// | Aspect                | PlainFormPropDef      | ManagedOptFormPropDef     | LookupOptFormPropDef      |
// +-----------------------+-----------------------+---------------------------+---------------------------+
// | Parent Class          | FormPropDef           | OptFormPropDef            | OptFormPropDef            |
// | Option Domain         | None                  | Preloaded / Finite        | Searchable / Paginated    |
// | UI Widget Family      | Text, Date, Bool,     | Dropdown, MultiDropdown,  | LOV Field,                |
// |                       | File, etc.            | TreeDropdown, RadioGroup  | Autocomplete              |
// | XData Backing         | None                  | Real XData (List/Tree)    | None (ID-based check)     |
// | Parent/Child Cascade  | No                    | Yes                       | Yes                       |
// | Baseline Extraction   | Batch Map (all props) | Per-prop (`OptValueWrap`) | Per-prop (`OptValueWrap`) |
// | Patch Extraction      | Per-prop (`PlainWrap`)| Per-prop (`OptValueWrap`) | Per-prop (`OptValueWrap`) |
// | Loads XData in Form?  | No                    | Yes                       | No (delegated to UI/LOV)  |
// | Orphan Item Support   | N/A                   | Yes (via XData)           | N/A (on-demand lookup)    |
// +-----------------------+-----------------------+---------------------------+---------------------------+
