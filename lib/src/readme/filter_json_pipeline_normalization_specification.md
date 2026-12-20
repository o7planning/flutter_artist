# FlutterArtist - 4-Tier Filter JSON Pipeline & Normalization Specification

> **Note:** This document provides a comprehensive architectural reference for the four progressive JSON representations generated from a `FilterModel`'s condition tree, the `EmptyConditionPolicy` Boolean algebra rules, single/multi/range criterion definitions (`SimpleVal` & `SimpleRangeVal`), compatible `FormBuilderField` widgets, static startup validation guards, runtime short-circuiting on `Block`, `Scalar`, and `LovModel`, and end-to-end JSON examples.

## 1. Why Four JSON Tiers? (The Compilation Pipeline)

In enterprise search forms, a declarative filter condition tree (e.g., `searchText~ AND (album~1 OR album~2)`) cannot be sent verbatim to a backend server when some UI inputs are left empty (`null`, `""`, or `[]`):

- Sending `{"field": "albumId", "operator": "equalTo", "value": null}` inside an `OR` group misleads naive SQL builders into querying `WHERE album_id IS NULL OR album_id = 2`, leaking unrelated records.
- Sending `{"field": "searchText", "operator": "containsIgnoreCase", "value": null}` forces every backend endpoint to write ad-hoc null-guard boilerplate.
- Conversely, pruning empty nodes immediately during UI state capture would destroy visibility in debug inspectors—developers would not see why a declared condition disappeared from the final payload.

`FlutterArtist` resolves this tension by separating filter serialization into a deterministic 4-tier pipeline:

```text
UI Controls (FilterPanel / FilterPatch)
       │
       ▼
┌───────────────────────────────────────────────────────────────────────┐
│ Tier 1: TildeBased JSON                                               │
│   - Keyed by `tildeCriterionName` (e.g., "album~1", "album~2")        │
│   - Holds raw Dart objects, `null` values, and `emptyPolicy`          │
└───────────────────────────────────────────────────────────────────────┘
       │
       ▼
┌───────────────────────────────────────────────────────────────────────┐
│ Tier 2: CriteriaBased JSON                                            │
│   - Keyed by logical `criterionBaseName` (e.g., "album")              │
│   - Holds raw Dart objects, `null` values, and `emptyPolicy`          │
└───────────────────────────────────────────────────────────────────────┘
       │  Applies `fieldName` mapping & `toFieldValue()` / `toRangeFieldValue()`
       ▼
┌───────────────────────────────────────────────────────────────────────┐
│ Tier 3: FieldBased JSON (Unpruned)                                    │
│   - Keyed by backend `fieldName` (e.g., "albumId")                    │
│   - Holds converted primitive values, `null`s, and `emptyPolicy`      │
│   - Diagnostic checkpoint ONLY — DO NOT send directly to the server   │
└───────────────────────────────────────────────────────────────────────┘
       │  Compiles bottom-up via `FilterConditionNormalizerUtils`
       ▼
┌───────────────────────────────────────────────────────────────────────┐
│ Tier 4: NormalizedFieldBased JSON (Canonical & Server-Ready)          │
│   - Prunes empty leaves, rewrites `isNull`/`isEmptyOrNull`, collapses │
│     Boolean constants, and unwraps single-child `AND`/`OR` groups     │
│   - Sent to the backend server AND used for `FilterCriteria.==`       │
└───────────────────────────────────────────────────────────────────────┘
```

## 2. Detailed Specification of Each JSON Tier

### Tier 1: TildeBased JSON

- **Purpose:** Verifies widget-to-model bindings on `FilterPanel` and `FilterPatch` keys alongside each condition's configured `EmptyConditionPolicy`.
- **Structure:**
  - Group node: `{"connector": "AND" | "OR", "conditions": [...]}`
  - Leaf node: `{"tildeCriterionName": "<base>~<suffix>", "value": <raw>, "operator": "<op>", "emptyPolicy": "<policy>"}`
- **Programmatic Access:**
  `filterModel.filterModelStructure.rootConditionGroupModel.toFilterCriteriaGroupXVal().toJson()`

### Tier 2: CriteriaBased JSON

- **Purpose:** Inspects the logical domain criteria before backend column mapping or custom field value transformations occur.
- **Structure:**
  - Group node: `{"connector": "AND" | "OR", "conditions": [...]}`
  - Leaf node: `{"criterionName": "<base>", "value": <raw>, "operator": "<op>", "emptyPolicy": "<policy>"}`
- **Programmatic Access:**
  `filterModel.filterModelStructure.rootConditionGroupModel.toFilterCriteriaGroupVal().toCriterionBasedJson()`

### Tier 3: FieldBased JSON (Unpruned)

- **Purpose:** Diagnostic bridge showing the exact static condition tree after mapping `criterionBaseName` -> `fieldName` and executing `toFieldValue()` or `toRangeFieldValue()`, while intentionally retaining empty values and `emptyPolicy` metadata.
- **Structure:**
  - Group node: `{"connector": "AND" | "OR", "conditions": [...]}`
  - Leaf node: `{"field": "<fieldName>", "operator": "<op>", "value": <converted>, "emptyPolicy": "<policy>"}`
- **Programmatic Access:**
  - Via `FilterCriteria`: `filterCriteria.fieldBasedJSON`
  - Via structure: `rootConditionGroupModel.toFilterCriteriaGroupVal().toFieldBasedJson(throwIfError: false)`

### Tier 4: NormalizedFieldBased JSON (Canonical & Server-Ready)

- **Purpose:** The minimal, logically sound query AST produced by `FilterConditionNormalizerUtils.normalize`. This is the canonical payload transmitted to backend APIs.
- **Possible Root Shapes:**
  1. Unfiltered Query (`filterCriteria.isUnfiltered == true`): `{}` (All conditions were omitted or evaluated to Boolean `TRUE`).
  2. Contradiction / Empty Result (`filterCriteria.isContradiction == true`): `{"operator": "contradiction"}` (Tree collapsed to Boolean `FALSE`).
  3. Single Active Condition (Unwrapped Root): `{"field": "<fieldName>", "operator": "<op>", "value": <val>}` or unary `{"field": "<fieldName>", "operator": "isNull"}`.
  4. Compound Boolean Group: `{"connector": "AND" | "OR", "conditions": [ ...2 or more active nodes... ]}`.
- **Value Equality Impact (`FilterCriteria.==` and `hashCode`):**
  `FilterCriteria` implements `==` and `hashCode` using `normalizedFieldBasedJSON`. Consequently, changing a field from `null` to `""` (when both normalize to `omit`) produces the exact same `normalizedFieldBasedJSON`, preventing false-positive stale invalidations on bound `Block`s, `Scalar`s, and `LovModel`s.
- **Programmatic Access:**
  - `filterCriteria.normalizedFieldBasedJSON`
  - `filterCriteria.isUnfiltered`
  - `filterCriteria.isContradiction`
  - `filterCriteria.fieldNormalizationTraces` (`List<FilterNormalizationTrace>`)

## 3. Single, Multi, and Range Criteria (`SimpleVal` vs. `SimpleRangeVal`)

`SimpleVal` remains strictly scalar (representing a single primitive value: `String`, `int`, `double`, or `bool`), while collection and range criteria are modeled explicitly without type ambiguity:

1. **Single-Value Criterion (`PlainFilterCriterionDef<V>(...)`):**
   - Runtime model: `PlainSvTildeFilterCriterionModel<V>` (holds `V?`).
   - Uses `toFieldValue: (V? raw) => SimpleVal` when `V` is not primitive.
   - Paired with unary or binary scalar operators (`equalTo`, `contains`, `isNull`, etc.).
   - Compatible `FormBuilderField` widgets: `FormBuilderTextField`, `FormBuilderCheckbox` / `FormBuilderSwitch`, `FormBuilderSlider` / `FormBuilderRatingBar`, `FormBuilderDateTimePicker`, `FormBuilderTouchSpin`, `FormBuilderColorPickerField`, `FormBuilderPhoneField`, `FormBuilderChoiceChips<V>` / `FormBuilderRadioGroup<V>`.
2. **Multi-Value Criterion (`PlainFilterCriterionDef<V>.multi(...)`):**
   - Runtime model: `PlainMvTildeFilterCriterionModel<V>` (holds `List<V>?`).
   - Generic `<V>` is the ELEMENT type (symmetric with `ManagedOpt.multiSelection`).
   - Uses element-level `toFieldValue: (V? item) => SimpleVal` when `V` is not primitive.
   - Paired with collection operators (`FilterOperator.inCollection`, `notInCollection`).
   - Serializes as a JSON array `[v1, v2, ...]`.
   - Compatible `FormBuilderField` widgets: `FormBuilderFilterChips<V>`, `FormBuilderCheckboxGroup<V>`, `FormBuilderChipsInput<V>`, and custom multi-select `FormBuilderField<List<V>>`.
3. **Two-Endpoint Range Criterion (`PlainFilterCriterionDef<V>.range(...)`):**
   - Runtime model: `PlainSvTildeFilterCriterionModel<V>` (holds `V?`).
   - Requires `toRangeFieldValue: (V? range) => SimpleRangeVal?` returning `SimpleRangeVal(start: SimpleVal, end: SimpleVal)` (or `SimpleRangeVal.ofString(...)` / `ofInt(...)` / `ofDouble(...)`).
   - Paired with range operators (`FilterOperator.between`, `notBetween`).
   - Serializes as a 2-element JSON array `[start, end]`.
   - If both endpoints are `null` (`isBothNull`), treated as empty (`emptyPolicy` applies).
   - If only one endpoint is `null` (`isPartiallyNull`), throws `FilterConditionInvalidRangeValueError` (`AppError`).
   - Compatible `FormBuilderField` widgets: `FormBuilderDateRangePicker`, `FormBuilderRangeSlider`, and custom range `FormBuilderField<V>`.

> **Important:** Do NOT attach `onChanged`, `onSubmitted`, or `onEditingComplete` directly to `FormBuilderField` widgets inside a `FilterPanel`. `_FieldOnChangedGuard` blocks them at runtime. Handle field reactions in `FilterModel.onPlainTildeCriterionChanged()` / `onOptTildeCriterionChanged()`.

## 4. Emptiness Detection & Two-Phase Evaluation

Configured per condition leaf via `FilterConditionDef.simple(...)`:

- `emptyPolicy` (default: `EmptyConditionPolicy.omit`)
- `treatEmptyAsNull` (default: `true`)

What is considered "empty"?

1. `value == null` is ALWAYS empty regardless of `treatEmptyAsNull`.
2. When `treatEmptyAsNull == true` (default): empty `String` (`""`), empty `Iterable` / `List` (`[]`), empty `Map` (`{}`).
3. When `treatEmptyAsNull == false`: only `value == null` is treated as empty; `""` is preserved as an explicit empty-string operand.

Two-Phase Emptiness Check (Pre-Conversion & Post-Conversion):

- **Phase 1 (Raw Value):** Checked before calling `criterionDef._convert(value)`.
- **Phase 2 (Converted Field Value):** Checked AFTER `criterionDef._convert(value)` to catch sentinel UI option objects or empty `SimpleRangeVal` bounds.

## 5. `EmptyConditionPolicy` & Boolean Algebra Reduction Rules

| Policy | Algebraic Meaning | Behavior in `AND` | Behavior in `OR` |
| :--- | :--- | :--- | :--- |
| `EmptyConditionPolicy.omit` (default) | Omitted (Identity) | Removed from `conditions` (0 left -> omit group; 1 left -> unwrap) | Removed from `conditions` (0 left -> omit group; 1 left -> unwrap) |
| `EmptyConditionPolicy.asIsNull` | Unary Predicate | Kept as active leaf with `operator: "isNull"` | Kept as active leaf with `operator: "isNull"` |
| `EmptyConditionPolicy.asIsEmptyOrNull` | Unary Predicate | Kept as active leaf with `operator: "isEmptyOrNull"` | Kept as active leaf with `operator: "isEmptyOrNull"` |
| `EmptyConditionPolicy.alwaysTrue` | Boolean `TRUE` | Identity (`X AND TRUE = X`): leaf omitted | Annihilator (`X OR TRUE = TRUE`): collapses group to `TRUE` |
| `EmptyConditionPolicy.alwaysFalse` | Boolean `FALSE` | Annihilator (`X AND FALSE = FALSE`): collapses to `FALSE` | Identity (`X OR FALSE = X`): leaf omitted |
| `EmptyConditionPolicy.forbid` | Validation Error | Throws `FilterConditionEmptyForbiddenError` (or emits `"error"` in inspector) | Same as `AND` |

**Group Unwrapping Rule:** Whenever an `AND` or `OR` group is reduced to a single active child node, its redundant wrapper is unwrapped recursively up to `#ROOT-GROUP`.

## 6. Operator Classification & Static Startup Validation Guards

1. **Unary Operators (`isUnary == true`):** `isNull`, `isNotNull`, `isEmpty`, `isNotEmpty`, `isEmptyOrNull`, `isNotEmptyOrNull`. Require `emptyPolicy == EmptyConditionPolicy.omit`.
2. **Collection Operators (`isCollection == true`):** `inCollection`, `notInCollection`. Require `treatEmptyAsNull: true` and a multi-value criterion.
3. **Range Operators (`isRange == true`):** `between`, `notBetween`. Require `treatEmptyAsNull: true` and `PlainFilterCriterionDef.range(...)`.
4. **Binary Scalar Operators (12 operators):** `equalTo`, `notEqualTo`, `greaterThan`, `greaterThanOrEqualTo`, `lessThan`, `lessThanOrEqualTo`, `contains`, `containsIgnoreCase`, `startsWith`, `startsWithIgnoreCase`, `endsWith`, `endsWithIgnoreCase`. Cannot be used on `.multi` or `.range` criteria.

## 7. Worked Examples Across All 4 JSON Tiers

### Example 1: `omit` Policy + Bottom-Up Group Unwrapping (`Song56aFilterModel`)

Runtime state: `searchText~` = `""` (`omit`), `album~1` = `null` (`omit`), `album~2` = `AlbumInfo(2, "Uncategorized")` (`omit`).

- **Tier 4 (NormalizedFieldBased JSON):**

```json
{
  "field": "albumId",
  "operator": "equalTo",
  "value": 2
}
```

### Example 2: Range (`between`) & Multi (`in`)

```json
{
  "connector": "AND",
  "conditions": [
    {
      "field": "birthday",
      "operator": "between",
      "value": [
        "2000-01-01T00:00:00.000",
        "2005-12-31T00:00:00.000"
      ]
    },
    {
      "field": "tagCode",
      "operator": "in",
      "value": [
        "rock",
        "pop"
      ]
    }
  ]
}
```

### Example 3: `asIsNull` & `asIsEmptyOrNull` Rewriting

```json
{
  "connector": "AND",
  "conditions": [
    {
      "field": "searchText",
      "operator": "isEmptyOrNull"
    },
    {
      "connector": "OR",
      "conditions": [
        {
          "field": "albumId",
          "operator": "equalTo",
          "value": 1
        },
        {
          "field": "albumId",
          "operator": "isNull"
        }
      ]
    }
  ]
}
```

### Example 4: `alwaysFalse` -> Boolean Contradiction

```json
{
  "operator": "contradiction"
}
```

Runtime effect: `Block._unitQuery()`, `Scalar._unitQuery()`, and `LovModel._unitQuery()` short-circuit without calling `performQuery()`.