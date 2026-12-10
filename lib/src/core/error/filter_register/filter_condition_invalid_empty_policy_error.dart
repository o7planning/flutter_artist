part of '_filter_model_register_error.dart';

/// Thrown during [FilterModel] structure registration when a [FilterSimpleConditionDef]
/// declares an incompatible [EmptyConditionPolicy] or `treatEmptyAsNull` setting
/// for its [FilterOperator].
class FilterConditionInvalidEmptyPolicyError extends FilterModelRegisterError {
  final String tildeCriterionName;
  final FilterOperator operator;
  final EmptyConditionPolicy emptyPolicy;
  final String reason;

  FilterConditionInvalidEmptyPolicyError({
    required this.tildeCriterionName,
    required this.operator,
    required this.emptyPolicy,
    required this.reason,
  });

  @override
  String toString() {
    return "Invalid EmptyConditionPolicy '${emptyPolicy.name}' on '$tildeCriterionName' "
        "(operator: '${operator.text}'): $reason";
  }
}
