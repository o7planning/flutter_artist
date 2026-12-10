part of '_enums.dart';

/// Defines how a binary or collection filter condition behaves when its
/// resolved field value is empty (`null`, empty [String], or empty [Iterable]/[Map]).
enum EmptyConditionPolicy {
  /// Omits this condition leaf from the normalized query AST.
  ///
  /// Empty parent groups (`AND`/`OR`) are pruned recursively, and groups
  /// reduced to a single child are unwrapped automatically.
  omit,

  /// Converts this condition into a unary `isNull` check (`<field> IS NULL`),
  /// ignoring the original binary operator.
  asIsNull,

  /// Converts this condition into a unary `isEmptyOrNull` check
  /// (`<field> IS NULL OR <field> = ''`), ignoring the original binary operator.
  asIsEmptyOrNull,

  /// Evaluates this condition leaf to Boolean `TRUE` (`1 = 1`).
  ///
  /// - Inside an `AND` group: acts as identity (neutral element) and is omitted.
  /// - Inside an `OR` group: collapses the entire `OR` group to `TRUE`.
  alwaysTrue,

  /// Evaluates this condition leaf to Boolean `FALSE` (`1 = 0`).
  ///
  /// - Inside an `AND` group: collapses the entire `AND` group to a
  ///   contradiction (`FALSE`), short-circuiting `Block` and `Scalar` queries.
  /// - Inside an `OR` group: acts as identity (neutral element) and is omitted.
  alwaysFalse,

  /// Prohibits empty values and throws a [FilterConditionEmptyForbiddenError]
  /// during normalization before any backend request is dispatched.
  forbid,
}
