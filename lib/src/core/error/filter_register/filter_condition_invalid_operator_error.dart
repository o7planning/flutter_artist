part of '_filter_model_register_error.dart';

/// Thrown during [FilterModel] structure registration when a [FilterSimpleConditionDef]
/// uses a [FilterOperator] whose operand cardinality (`single`, `multi`, or `range`)
/// is incompatible with the referenced [FilterCriterionDef].
class FilterConditionInvalidOperatorError extends FilterModelRegisterError {
  final String tildeCriterionName;
  final String criterionBaseName;
  final FilterOperator operator;
  final String reason;

  FilterConditionInvalidOperatorError({
    required this.tildeCriterionName,
    required this.criterionBaseName,
    required this.operator,
    required this.reason,
  });

  @override
  String toString() {
    return "Invalid FilterOperator '${operator.text}' on '$tildeCriterionName' "
        "(criterion: '$criterionBaseName'): $reason";
  }
}
