part of '_filter_model_register_error.dart';

/// Thrown at runtime when a filter condition configured with
/// [EmptyConditionPolicy.forbid] resolves to an empty value.
class FilterConditionEmptyForbiddenError extends AppError {
  final String criterionName;
  final String fieldName;

  FilterConditionEmptyForbiddenError({
    required this.criterionName,
    required this.fieldName,
  }) : super(
          errorMessage:
              "Filter criterion '$criterionName' (field: '$fieldName') cannot be empty "
              "because it is configured with EmptyConditionPolicy.forbid.",
        );
}
