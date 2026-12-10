part of '_enums.dart';


/// Distinguishes the value cardinality of a [PlainFilterCriterionDef].
enum PlainCriterionValueKind {
  /// Holds a single value of type `V?` (e.g., `String`, `int`, `DateTime`).
  single,

  /// Holds a collection of elements `List<V>?` (e.g., tag/chip lists for `in`/`notIn`).
  multi,

  /// Holds a two-endpoint range object `V?` (e.g., `DateTimeRange`, `RangeValues`)
  /// converted via [SimpleRangeValConverter] for `between`/`notBetween`.
  range,
}
