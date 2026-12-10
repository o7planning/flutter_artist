// =============================================================================
// FLUTTER ARTIST - 4-TIER FILTER JSON PIPELINE & NORMALIZATION SPECIFICATION
// =============================================================================
//
// NOTE: This documentation-only file provides a comprehensive architectural
// reference for the four progressive JSON representations generated from a
// FilterModel's condition tree, the [EmptyConditionPolicy] Boolean algebra
// rules, single/multi/range criterion definitions (`SimpleVal` &
// `SimpleRangeVal`), compatible `FormBuilderField` widgets, static startup
// validation guards, runtime short-circuiting on [Block], [Scalar], and
// [LovModel], and end-to-end JSON examples.
//
// =============================================================================
// 1. WHY FOUR JSON TIERS? (THE COMPILATION PIPELINE)
// =============================================================================
//
// In enterprise search forms, a declarative filter condition tree (e.g.,
// `searchText~ AND (album~1 OR album~2)`) cannot be sent verbatim to a backend
// server when some UI inputs are left empty (`null`, `""`, or `[]`):
//   - Sending `{"field": "albumId", "operator": "equalTo", "value": null}`
//     inside an `OR` group misleads naive SQL builders into querying
//     `WHERE album_id IS NULL OR album_id = 2`, leaking unrelated records.
//   - Sending `{"field": "searchText", "operator": "containsIgnoreCase", "value": null}`
//     forces every backend endpoint to write ad-hoc null-guard boilerplate.
//   - Conversely, pruning empty nodes immediately during UI state capture
//     would destroy visibility in debug inspectors—developers would not see why
//     a declared condition disappeared from the final payload.
//
// FlutterArtist resolves this tension by separating filter serialization into
// a deterministic 4-tier pipeline:
//
//   UI Controls (FilterPanel / FilterPatch)
//          │
//          ▼
//   ┌───────────────────────────────────────────────────────────────────────┐
//   │ Tier 1: TildeBased JSON                                               │
//   │   - Keyed by `tildeCriterionName` (e.g., "album~1", "album~2")        │
//   │   - Holds raw Dart objects, `null` values, and `emptyPolicy`          │
//   └───────────────────────────────────────────────────────────────────────┘
//          │
//          ▼
//   ┌───────────────────────────────────────────────────────────────────────┐
//   │ Tier 2: CriteriaBased JSON                                            │
//   │   - Keyed by logical `criterionBaseName` (e.g., "album")              │
//   │   - Holds raw Dart objects, `null` values, and `emptyPolicy`          │
//   └───────────────────────────────────────────────────────────────────────┘
//          │  Applies `fieldName` mapping & `toFieldValue()` / `toRangeFieldValue()`
//          ▼
//   ┌───────────────────────────────────────────────────────────────────────┐
//   │ Tier 3: FieldBased JSON (Unpruned)                                    │
//   │   - Keyed by backend `fieldName` (e.g., "albumId")                    │
//   │   - Holds converted primitive values, `null`s, and `emptyPolicy`      │
//   │   - Diagnostic checkpoint ONLY — DO NOT send directly to the server   │
//   └───────────────────────────────────────────────────────────────────────┘
//          │  Compiles bottom-up via `FilterConditionNormalizerUtils`
//          ▼
//   ┌───────────────────────────────────────────────────────────────────────┐
//   │ Tier 4: NormalizedFieldBased JSON (Canonical & Server-Ready)          │
//   │   - Prunes empty leaves, rewrites `isNull`/`isEmptyOrNull`, collapses │
//   │     Boolean constants, and unwraps single-child `AND`/`OR` groups     │
//   │   - Sent to the backend server AND used for `FilterCriteria.==`       │
//   └───────────────────────────────────────────────────────────────────────┘
//
// =============================================================================
// 2. DETAILED SPECIFICATION OF EACH JSON TIER
// =============================================================================
//
// -----------------------------------------------------------------------------
// TIER 1: TildeBased JSON
// -----------------------------------------------------------------------------
// Purpose:
//   Verifies widget-to-model bindings on `FilterPanel` and `FilterPatch` keys
//   alongside each condition's configured `EmptyConditionPolicy`.
// Structure:
//   - Group node: `{"connector": "AND" | "OR", "conditions": [...]}`
//   - Leaf node:  `{"tildeCriterionName": "<base>~<suffix>", "value": <raw>, "operator": "<op>", "emptyPolicy": "<policy>"}`
// Programmatic Access:
//   `filterModel.filterModelStructure.rootConditionGroupModel.toFilterCriteriaGroupXVal().toJson()`
//
// -----------------------------------------------------------------------------
// TIER 2: CriteriaBased JSON
// -----------------------------------------------------------------------------
// Purpose:
//   Inspects the logical domain criteria before backend column mapping or
//   custom field value transformations occur.
// Structure:
//   - Group node: `{"connector": "AND" | "OR", "conditions": [...]}`
//   - Leaf node:  `{"criterionName": "<base>", "value": <raw>, "operator": "<op>", "emptyPolicy": "<policy>"}`
// Programmatic Access:
//   `filterModel.filterModelStructure.rootConditionGroupModel.toFilterCriteriaGroupVal().toCriterionBasedJson()`
//
// -----------------------------------------------------------------------------
// TIER 3: FieldBased JSON (Unpruned)
// -----------------------------------------------------------------------------
// Purpose:
//   Diagnostic bridge showing the exact static condition tree after mapping
//   `criterionBaseName` -> `fieldName` and executing `toFieldValue()` or
//   `toRangeFieldValue()`, while intentionally retaining empty values and
//   `emptyPolicy` metadata.
// Structure:
//   - Group node: `{"connector": "AND" | "OR", "conditions": [...]}`
//   - Leaf node:  `{"field": "<fieldName>", "operator": "<op>", "value": <converted>, "emptyPolicy": "<policy>"}`
// Programmatic Access:
//   - Via `FilterCriteria`: `filterCriteria.fieldBasedJSON`
//   - Via structure: `rootConditionGroupModel.toFilterCriteriaGroupVal().toFieldBasedJson(throwIfError: false)`
//
// -----------------------------------------------------------------------------
// TIER 4: NormalizedFieldBased JSON (Canonical & Server-Ready)
// -----------------------------------------------------------------------------
// Purpose:
//   The minimal, logically sound query AST produced by
//   [FilterConditionNormalizerUtils.normalize]. This is the canonical payload
//   transmitted to backend APIs.
// Possible Root Shapes:
//   1. Unfiltered Query (`filterCriteria.isUnfiltered == true`):
//      `{}` (All conditions were omitted or evaluated to Boolean `TRUE`).
//   2. Contradiction / Empty Result (`filterCriteria.isContradiction == true`):
//      `{"operator": "contradiction"}` (Tree collapsed to Boolean `FALSE`).
//   3. Single Active Condition (Unwrapped Root):
//      `{"field": "<fieldName>", "operator": "<op>", "value": <val>}`
//      or unary `{"field": "<fieldName>", "operator": "isNull"}`
//   4. Compound Boolean Group:
//      `{"connector": "AND" | "OR", "conditions": [ ...2 or more active nodes... ]}`
// Value Equality Impact (`FilterCriteria.==` and `hashCode`):
//   `FilterCriteria` implements `==` and `hashCode` using `normalizedFieldBasedJSON`.
//   Consequently, changing a field from `null` to `""` (when both normalize to
//   `omit`) produces the exact same `normalizedFieldBasedJSON`, preventing
//   false-positive stale invalidations on bound [Block]s, [Scalar]s, and [LovModel]s.
// Programmatic Access:
//   - `filterCriteria.normalizedFieldBasedJSON`
//   - `filterCriteria.isUnfiltered`
//   - `filterCriteria.isContradiction`
//   - `filterCriteria.fieldNormalizationTraces` (List<FilterNormalizationTrace>)
//
// =============================================================================
// 3. SINGLE, MULTI, AND RANGE CRITERIA (`SimpleVal` vs. `SimpleRangeVal`)
// =============================================================================
//
// `SimpleVal` remains strictly scalar (representing a single primitive value:
// `String`, `int`, `double`, or `bool`), while collection and range criteria
// are modeled explicitly without type ambiguity:
//
//   1. Single-Value Criterion (`PlainFilterCriterionDef<V>(...)`):
//      - Runtime model: `PlainSvTildeFilterCriterionModel<V>` (holds `V?`).
//      - Uses `toFieldValue: (V? raw) => SimpleVal` when `V` is not primitive.
//      - Paired with unary or binary scalar operators (`equalTo`, `contains`, `isNull`, etc.).
//      - Compatible `FormBuilderField` widgets:
//          * `FormBuilderTextField` (`String?`)
//          * `FormBuilderCheckbox` / `FormBuilderSwitch` (`bool?`)
//          * `FormBuilderSlider` (`double?`) / `FormBuilderRatingBar` (`double?`)
//          * `FormBuilderDateTimePicker` (`DateTime?`)
//          * `FormBuilderTouchSpin` (`num?`) / `FormBuilderColorPickerField` (`Color?`)
//          * `FormBuilderPhoneField` (`String?`)
//          * `FormBuilderChoiceChips<V>` / `FormBuilderRadioGroup<V>` (`V?`)
//
//   2. Multi-Value Criterion (`PlainFilterCriterionDef<V>.multi(...)`):
//      - Runtime model: `PlainMvTildeFilterCriterionModel<V>` (holds `List<V>?`).
//      - Generic `<V>` is the ELEMENT type (symmetric with `ManagedOpt.multiSelection`).
//      - Uses element-level `toFieldValue: (V? item) => SimpleVal` when `V` is not primitive.
//      - Paired with collection operators (`FilterOperator.inCollection`, `notInCollection`).
//      - Serializes as a JSON array `[v1, v2, ...]`.
//      - Compatible `FormBuilderField` widgets:
//          * `FormBuilderFilterChips<V>` (`List<V>?`, `flutter_form_builder`)
//          * `FormBuilderCheckboxGroup<V>` (`List<V>?`, `flutter_form_builder`)
//          * `FormBuilderChipsInput<V>` (`List<V>?`, `form_builder_extra_fields`)
//          * Custom `FormBuilderField<List<V>>` wrapping external multi-select pickers
//            (e.g., `CalendarDatePicker2` in `multi` mode).
//
//   3. Two-Endpoint Range Criterion (`PlainFilterCriterionDef<V>.range(...)`):
//      - Runtime model: `PlainSvTildeFilterCriterionModel<V>` (holds `V?`).
//      - Requires `toRangeFieldValue: (V? range) => SimpleRangeVal?` returning
//        `SimpleRangeVal(start: SimpleVal, end: SimpleVal)` (or `SimpleRangeVal.ofString(...)` /
//        `ofInt(...)` / `ofDouble(...)`).
//      - Paired with range operators (`FilterOperator.between`, `notBetween`).
//      - Serializes as a 2-element JSON array `[start, end]`.
//      - If both endpoints are `null` (`isBothNull`), treated as empty (`emptyPolicy` applies).
//      - If only one endpoint is `null` (`isPartiallyNull`), throws
//        [FilterConditionInvalidRangeValueError] (`AppError`).
//      - Compatible `FormBuilderField` widgets:
//          * `FormBuilderDateRangePicker` (`DateTimeRange?`, `flutter_form_builder`)
//          * `FormBuilderRangeSlider` (`RangeValues?`, `flutter_form_builder`)
//          * Custom `FormBuilderField<V>` wrapping third-party range pickers.
//
// =============================================================================
// 4. EMPTINESS DETECTION & TWO-PHASE EVALUATION
// =============================================================================
//
// Configured per condition leaf via `FilterConditionDef.simple(...)`:
//   - `emptyPolicy` (default: `EmptyConditionPolicy.omit`)
//   - `treatEmptyAsNull` (default: `true`)
//
// What is considered "empty"?
//   1. `value == null` is ALWAYS empty regardless of `treatEmptyAsNull`.
//   2. When `treatEmptyAsNull == true` (default):
//      - Empty `String` (`""`)
//      - Empty `Iterable` / `List` (`[]`)
//      - Empty `Map` (`{}`)
//   3. When `treatEmptyAsNull == false`:
//      - Only `value == null` is treated as empty; `""` is preserved as an
//        explicit empty-string operand (e.g., `field == ""`).
//
// Two-Phase Emptiness Check (Pre-Conversion & Post-Conversion):
//   - Phase 1 (Raw Value): Checked before calling `criterionDef._convert(value)`.
//     If raw value is empty, `emptyPolicy` triggers immediately.
//   - Phase 2 (Converted Field Value): Checked AFTER `criterionDef._convert(value)`.
//     This catches sentinel UI option objects (e.g., `CategoryInfo(id: null, name: "All")`)
//     or empty `SimpleRangeVal` bounds that convert to `null` in Tier 3.
//
// =============================================================================
// 5. `EmptyConditionPolicy` & BOOLEAN ALGEBRA REDUCTION RULES
// =============================================================================
//
// When a non-unary condition leaf resolves to an empty value, the normalizer
// maps it to an algebraic state and reduces parent groups bottom-up:
//
//   Policy                        Algebraic Meaning   Behavior in `AND`               Behavior in `OR`
//   ----------------------------------------------------------------------------------------------------------
//   EmptyConditionPolicy.omit     Omitted (Identity)  Removed from `conditions`       Removed from `conditions`
//   (default)                                         (If 0 left -> omit group;       (If 0 left -> omit group;
//                                                      if 1 left -> unwrap child)      if 1 left -> unwrap child)
//
//   EmptyConditionPolicy.asIsNull Unary Predicate     Kept as active leaf with        Kept as active leaf with
//                                                     `operator: "isNull"` (no value) `operator: "isNull"` (no value)
//
//   EmptyConditionPolicy          Unary Predicate     Kept as active leaf with        Kept as active leaf with
//     .asIsEmptyOrNull                                `operator: "isEmptyOrNull"`     `operator: "isEmptyOrNull"`
//
//   EmptyConditionPolicy          Boolean `TRUE`      Identity (`X AND TRUE = X`):      Annihilator (`X OR TRUE = TRUE`):
//     .alwaysTrue                 (`1 = 1`)           Leaf is omitted                   Entire `OR` group collapses to
//                                                                                       `TRUE` (swallows sibling branches)
//
//   EmptyConditionPolicy          Boolean `FALSE`     Annihilator (`X AND FALSE = FALSE`): Identity (`X OR FALSE = X`):
//     .alwaysFalse                (`1 = 0`)           Entire `AND` group collapses to   Leaf is omitted
//                                                     `FALSE` (Root -> `contradiction`)
//
//   EmptyConditionPolicy.forbid   Validation Error    Throws [FilterConditionEmptyForbiddenError] (`AppError`)
//                                                     when `throwIfError == true`; emits diagnostic `"error"`
//                                                     key in Inspector when `throwIfError == false`.
//
// Group Unwrapping Rule:
//   Whenever an `AND` or `OR` group is reduced to a SINGLE active child node,
//   its redundant group wrapper is unwrapped and replaced directly by that child.
//   This applies recursively all the way up to `#ROOT-GROUP`.
//
// =============================================================================
// 6. OPERATOR CLASSIFICATION & STATIC STARTUP VALIDATION GUARDS
// =============================================================================
//
// [FilterOperator] is partitioned into four semantic categories, validated at
// startup during `FilterModelStructure` initialization:
//
//   1. Unary Operators (`operator.isUnary == true`):
//      `isNull`, `isNotNull`, `isEmpty`, `isNotEmpty`, `isEmptyOrNull`, `isNotEmptyOrNull`
//      - Take NO operand value (`value` is omitted in Tier 4 JSON).
//      - Always remain active during normalization regardless of field value.
//      - Guard: Any `emptyPolicy != EmptyConditionPolicy.omit` throws
//        [FilterConditionInvalidEmptyPolicyError].
//
//   2. Collection Operators (`operator.isCollection == true`):
//      `inCollection` ("in"), `notInCollection` ("notIn")
//      - Guard 1: Requires `treatEmptyAsNull: true` ([FilterConditionInvalidEmptyPolicyError]).
//      - Guard 2: Requires a multi-value criterion (`PlainFilterCriterionDef.multi`
//        or `OptFilterCriterionDef` with `OptSelectionMode.multi`), otherwise throws
//        [FilterConditionInvalidOperatorError].
//
//   3. Range Operators (`operator.isRange == true`):
//      `between` ("between"), `notBetween` ("notBetween")
//      - Guard 1: Requires `treatEmptyAsNull: true` ([FilterConditionInvalidEmptyPolicyError]).
//      - Guard 2: Requires `PlainFilterCriterionDef.range(...)`, otherwise throws
//        [FilterConditionInvalidOperatorError].
//
//   4. Binary Scalar Operators (12 operators):
//      `equalTo`, `notEqualTo`, `greaterThan`, `greaterThanOrEqualTo`,
//      `lessThan`, `lessThanOrEqualTo`, `contains`, `containsIgnoreCase`,
//      `startsWith`, `startsWithIgnoreCase`, `endsWith`, `endsWithIgnoreCase`
//      - Support all 6 [EmptyConditionPolicy] values and `treatEmptyAsNull`.
//      - Guard: Cannot be used on `.multi` or `.range` criteria
//        ([FilterConditionInvalidOperatorError]).
//
// =============================================================================
// 7. WORKED EXAMPLES ACROSS ALL 4 JSON TIERS
// =============================================================================
//
// -----------------------------------------------------------------------------
// EXAMPLE 1: `omit` Policy + Bottom-Up Group Unwrapping (`Song56aFilterModel`)
// -----------------------------------------------------------------------------
// Runtime State:
//   - `searchText~` = "" (empty string)             [emptyPolicy: omit]
//   - `album~1`     = null                          [emptyPolicy: omit]
//   - `album~2`     = AlbumInfo(2, "Uncategorized") [emptyPolicy: omit]
//
// [Tier 1 - TildeBased JSON]:
// {
//   "connector": "AND",
//   "conditions": [
//     {
//       "tildeCriterionName": "searchText~",
//       "value": "",
//       "operator": "containsIgnoreCase",
//       "emptyPolicy": "omit"
//     },
//     {
//       "connector": "OR",
//       "conditions": [
//         {
//           "tildeCriterionName": "album~1",
//           "value": null,
//           "operator": "equalTo",
//           "emptyPolicy": "omit"
//         },
//         {
//           "tildeCriterionName": "album~2",
//           "value": "AlbumInfo(2, Uncategorized)",
//           "operator": "equalTo",
//           "emptyPolicy": "omit"
//         }
//       ]
//     }
//   ]
// }
//
// [Tier 2 - CriteriaBased JSON]:
// {
//   "connector": "AND",
//   "conditions": [
//     {
//       "criterionName": "searchText",
//       "value": "",
//       "operator": "containsIgnoreCase",
//       "emptyPolicy": "omit"
//     },
//     {
//       "connector": "OR",
//       "conditions": [
//         {
//           "criterionName": "album",
//           "value": null,
//           "operator": "equalTo",
//           "emptyPolicy": "omit"
//         },
//         {
//           "criterionName": "album",
//           "value": "AlbumInfo(2, Uncategorized)",
//           "operator": "equalTo",
//           "emptyPolicy": "omit"
//         }
//       ]
//     }
//   ]
// }
//
// [Tier 3 - FieldBased JSON (Unpruned)]:
// {
//   "connector": "AND",
//   "conditions": [
//     {
//       "field": "searchText",
//       "operator": "containsIgnoreCase",
//       "value": "",
//       "emptyPolicy": "omit"
//     },
//     {
//       "connector": "OR",
//       "conditions": [
//         {
//           "field": "albumId",
//           "operator": "equalTo",
//           "value": null,
//           "emptyPolicy": "omit"
//         },
//         {
//           "field": "albumId",
//           "operator": "equalTo",
//           "value": 2,
//           "emptyPolicy": "omit"
//         }
//       ]
//     }
//   ]
// }
//
// [Tier 4 - NormalizedFieldBased JSON (Server-Ready)]:
// {
//   "field": "albumId",
//   "operator": "equalTo",
//   "value": 2
// }
//
// -----------------------------------------------------------------------------
// EXAMPLE 2: Range (`DateTimeRange` + `between`) & Multi (`List<String>` + `in`)
// -----------------------------------------------------------------------------
// Schema:
//   - `PlainFilterCriterionDef<DateTimeRange>.range(criterionBaseName: 'birthday', fieldName: 'birthday', toRangeFieldValue: ...)`
//   - `PlainFilterCriterionDef<String>.multi(criterionBaseName: 'tags', fieldName: 'tagCode')`
//   - Conditions: `birthday~` (`between`) AND `tags~` (`inCollection`)
//
// Runtime State:
//   - `birthday~` = DateTimeRange(start: 2000-01-01, end: 2005-12-31)
//   - `tags~`     = ["rock", "pop"]
//
// [Tier 4 - NormalizedFieldBased JSON (Server-Ready)]:
// {
//   "connector": "AND",
//   "conditions": [
//     {
//       "field": "birthday",
//       "operator": "between",
//       "value": [
//         "2000-01-01T00:00:00.000",
//         "2005-12-31T00:00:00.000"
//       ]
//     },
//     {
//       "field": "tagCode",
//       "operator": "in",
//       "value": [
//         "rock",
//         "pop"
//       ]
//     }
//   ]
// }
//
// -----------------------------------------------------------------------------
// EXAMPLE 3: `asIsNull` & `asIsEmptyOrNull` Operator Rewriting
// -----------------------------------------------------------------------------
// Runtime State:
//   - `searchText~` = ""                       [emptyPolicy: asIsEmptyOrNull]
//   - `album~1`     = AlbumInfo(1, "Favorite") [emptyPolicy: omit]
//   - `album~2`     = null                     [emptyPolicy: asIsNull]
//
// [Tier 4 - NormalizedFieldBased JSON (Server-Ready)]:
// {
//   "connector": "AND",
//   "conditions": [
//     {
//       "field": "searchText",
//       "operator": "isEmptyOrNull"
//     },
//     {
//       "connector": "OR",
//       "conditions": [
//         {
//           "field": "albumId",
//           "operator": "equalTo",
//           "value": 1
//         },
//         {
//           "field": "albumId",
//           "operator": "isNull"
//         }
//       ]
//     }
//   ]
// }
//
// -----------------------------------------------------------------------------
// EXAMPLE 4: `alwaysFalse` -> Boolean Contradiction (`isContradiction == true`)
// -----------------------------------------------------------------------------
// Runtime State:
//   - `searchText~` = null [emptyPolicy: alwaysFalse]
//
// [Tier 4 - NormalizedFieldBased JSON]:
// {
//   "operator": "contradiction"
// }
//
// Runtime Effect: `Block._unitQuery()`, `Scalar._unitQuery()`, and
// `LovModel._unitQuery()` short-circuit without calling `performQuery()`.
