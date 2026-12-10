part of '_filter_model_register_error.dart';

/// Thrown at runtime when a range filter criterion (`PlainFilterCriterionDef.range`)
/// converts into a half-open [SimpleRangeVal] where only one of `start` or `end`
/// is `null` (which cannot form a valid `BETWEEN` predicate).
class FilterConditionInvalidRangeValueError extends AppError {
  final String criterionName;
  final String fieldName;

  FilterConditionInvalidRangeValueError({
    required this.criterionName,
    required this.fieldName,
  }) : super(
          errorMessage:
              "Range filter criterion '$criterionName' (field: '$fieldName') cannot have "
              "only one null endpoint; both 'start' and 'end' must be non-null (or both null).",
        );
}
