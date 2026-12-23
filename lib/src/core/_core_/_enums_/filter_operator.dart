part of '_enums.dart';

//*** /filter_operator.dart ***//

enum FilterOperator {
  equalTo("equalTo"),
  notEqualTo("notEqualTo"),
  greaterThan("greaterThan"),
  greaterThanOrEqualTo("greaterThanOrEqualTo"),
  lessThan("lessThan"),
  lessThanOrEqualTo("lessThanOrEqualTo"),
  contains("contains"),
  containsIgnoreCase("containsIgnoreCase"),
  startsWith("startsWith"),
  startsWithIgnoreCase("startsWithIgnoreCase"),
  endsWith("endsWith"),
  endsWithIgnoreCase("endsWithIgnoreCase"),
  between("between"),
  notBetween("notBetween"),
  isNull("isNull"),
  isNotNull("isNotNull"),
  isEmpty("isEmpty"),
  isNotEmpty("isNotEmpty"),
  isEmptyOrNull("isEmptyOrNull"),
  isNotEmptyOrNull("isNotEmptyOrNull"),
  inCollection("in"),
  notInCollection("notIn");

  final String text;

  const FilterOperator(this.text);

  /// Whether this operator is unary and takes no operand value.
  bool get isUnary =>
      switch (this) {
        FilterOperator.isNull ||
        FilterOperator.isNotNull ||
        FilterOperator.isEmpty ||
        FilterOperator.isNotEmpty ||
        FilterOperator.isEmptyOrNull ||
        FilterOperator.isNotEmptyOrNull =>
        true,
        _ => false,
      };

  /// Whether this operator expects a collection operand (`in`, `notIn`).
  bool get isCollection =>
      this == FilterOperator.inCollection ||
          this == FilterOperator.notInCollection;

  /// Whether this operator expects a two-endpoint range operand (`between`, `notBetween`).
  bool get isRange =>
      this == FilterOperator.between || this == FilterOperator.notBetween;
}
