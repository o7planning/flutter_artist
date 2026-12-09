part of '__built_in_model.dart';

// Example: [14809].
class IntIdFilterModel extends FilterModel<IntIdFilterCriteria> {
  final int? _idValue;

  IntIdFilterModel({int? idValue}) : _idValue = idValue;

  @override
  FilterModelStructure defineFilterModelStructure() {
    return FilterModelStructure(
      criteriaStructure: FilterCriteriaStructure(
        plainCriterionDefs: [
          PlainFilterCriterionDef<int>(criterionBaseName: 'id'),
        ],
        optCriterionDefs: [],
      ),
      conditionStructure: FilterConditionStructure(
        connector: FilterConnector.and,
        conditionDefs: [
          FilterConditionDef.simple(
            tildeCriterionName: "id$tildeSymbol",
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
    return PlainValueWrap.of(patchValue as int?);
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
      "id$tildeSymbol": _idValue,
    };
  }

  @override
  IntIdFilterCriteria createNewFilterCriteria({
    required Map<String, dynamic> tildeCriteriaMap,
  }) {
    return IntIdFilterCriteria(
      idValue: tildeCriteriaMap["id$tildeSymbol"],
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
