part of '../core.dart';

abstract class FilterCriteria {
  late final String __fieldBasedJSON;

  /// Full unpruned field-based JSON representation (retains empty values and
  /// configured [EmptyConditionPolicy] metadata for debugging/inspection).
  String get fieldBasedJSON => __fieldBasedJSON;

  late final FilterFieldNormalizationResult __normalizedFieldResult;
  late final String __normalizedFieldBasedJSON;

  /// Pruned and normalized field-based JSON representation ready to be sent
  /// to the backend server.
  String get normalizedFieldBasedJSON => __normalizedFieldBasedJSON;

  /// `true` when the normalized condition tree collapsed to Boolean `FALSE`
  /// (e.g., an empty criterion configured with [EmptyConditionPolicy.alwaysFalse] inside an `AND` group).
  bool get isContradiction => __normalizedFieldResult.isContradiction;

  /// `true` when all filter conditions were omitted or collapsed to Boolean `TRUE`,
  /// meaning no `WHERE` constraints apply.
  bool get isUnfiltered => __normalizedFieldResult.isUnfiltered;

  /// Diagnostic audit log describing how conditions and groups were pruned,
  /// rewritten, or unwrapped during normalization.
  List<FilterNormalizationTrace> get fieldNormalizationTraces =>
      __normalizedFieldResult.traces;

  late final FilterConditionGroupVal __baseCriteria;
  late final List<FilterCriterion> filterCriterionList;

  bool __ready = false;

  bool get ready => __ready;

  FilterCriteria();

  // Called from outside.
  void _initFilterCriteria({
    required FilterConditionGroupVal baseCriteria,
    required bool isPrecheck,
  }) {
    // LAZY Property:
    __baseCriteria = baseCriteria;
    __fieldBasedJSON = baseCriteria.toFieldBasedJson(throwIfError: true);
    __normalizedFieldResult =
        baseCriteria.toNormalizedFieldBasedResult(throwIfError: true);
    __normalizedFieldBasedJSON = __normalizedFieldResult.toJson();
    // LAZY Property:
    filterCriterionList = []; // registerSupportedCriteria();

    Map<String, FilterCriterion> baseNameFilterCriterionMap = {};
    Set<String> set2 = {};
    for (FilterCriterion filterCriterion in filterCriterionList) {
      if (baseNameFilterCriterionMap
          .containsKey(filterCriterion.filterCriterionName)) {
        if (isPrecheck) {
          throw FilterCriteriaDuplicateCriterionError(
            criterionBaseName: filterCriterion.filterCriterionName,
            filterCriteriaClassName: getClassNameWithoutGenerics(this),
          );
        } else {
          throw AppError(
            errorMessage:
                "Duplicate criterionBaseName '${filterCriterion.filterCriterionName}'. "
                "@see the ${getClassNameWithoutGenerics(this)}.registerSupportedCriteria() method for details.",
          );
        }
      }
      if (set2.contains(filterCriterion.filterFieldName)) {
        if (isPrecheck) {
          throw FilterCriteriaDuplicateFieldError(
            field: filterCriterion.filterFieldName,
            filterCriteriaClassName: getClassNameWithoutGenerics(this),
          );
        } else {
          throw AppError(
            errorMessage:
                "Duplicate jsonCriterionName '${filterCriterion.filterFieldName}'. "
                "@see the ${getClassNameWithoutGenerics(this)}.registerSupportedCriteria() method for details.",
          );
        }
      }
      baseNameFilterCriterionMap[filterCriterion.filterCriterionName] =
          filterCriterion;
      set2.add(filterCriterion.filterFieldName);
    }
    __ready = true;
  }

  @override
  bool operator ==(Object other) {
    if (other is! FilterCriteria) {
      return false;
    }
    return __normalizedFieldBasedJSON == other.__normalizedFieldBasedJSON;
  }

  @override
  int get hashCode => __normalizedFieldBasedJSON.hashCode;
}
