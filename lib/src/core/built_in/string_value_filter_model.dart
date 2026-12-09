part of '__built_in_model.dart';

class StringValueFilterModel extends FilterModel<StringValueFilterCriteria> {
  final String? _stringValue;

  StringValueFilterModel({required String? stringValue})
      : _stringValue = stringValue;

  @override
  FilterModelStructure defineFilterModelStructure() {
    return FilterModelStructure(
      criteriaStructure: FilterCriteriaStructure(
        plainCriterionDefs: [
          PlainFilterCriterionDef<String>(criterionBaseName: 'string'),
        ],
        optCriterionDefs: [],
      ),
      conditionStructure: FilterConditionStructure(
        connector: FilterConnector.and,
        conditionDefs: [
          FilterConditionDef.simple(
            tildeCriterionName: "string$tildeSymbol",
            operator: FilterOperator.equalTo,
          ),
        ],
      ),
    );
  }

  @override
  Future<XData?> performLoadManagedOptTildeCriterionXData({
    required String managedOptTildeCriterionName,
    required String managedOptCriterionBaseName,
    required Object? parentOptTildeCriterionValue,
    required OptSelectionMode optSelectionMode,
  }) async {
    return null;
  }

  @override
  Future<OptValueWrap> extractPatchValueForOptTildeCriterion({
    required String optTildeCriterionName,
    required String optCriterionBaseName,
    required String patchTildeCriterionName,
    required Object? parentOptTildeCriterionValue,
    required OptSelectionMode optSelectionMode,
    required XData? optTildeCriterionXData,
    required Object? patchValue,
  }) async {
    return OptValueWrap.ignore();
  }

  @override
  Future<PlainValueWrap> extractPatchValueForPlainTildeCriterion({
    required String tildeCriterionName,
    required String criterionBaseName,
    required String patchTildeCriterionName,
    required Object? patchValue,
  }) async {
    return PlainValueWrap.of(patchValue as String?);
  }

  @override
  OptValueWrap specifyDefaultValueForOptTildeCriterion({
    required String optTildeCriterionName,
    required String optCriterionBaseName,
    required Object? parentOptTildeCriterionValue,
    required XData? optTildeCriterionXData,
    required OptSelectionMode optSelectionMode,
  }) {
    return OptValueWrap.ignore();
  }

  @override
  Map<String, dynamic>? specifyDefaultValuesForPlainTildeCriteria() {
    return {
      "string$tildeSymbol": _stringValue,
    };
  }

  @override
  StringValueFilterCriteria createNewFilterCriteria({
    required Map<String, dynamic> tildeCriteriaMap,
  }) {
    return StringValueFilterCriteria(
      stringValue: tildeCriteriaMap["string$tildeSymbol"],
    );
  }

  @override
  FocusNavAction? resolveNextFocus({
    required String currentTildeCriterionName,
    required currentValue,
    required bool isCurrentFieldValid,
  }) {
    return null;
  }
}
