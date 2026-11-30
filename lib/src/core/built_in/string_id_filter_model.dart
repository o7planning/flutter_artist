part of '__built_in_model.dart';

class StringIdFilterModel
    extends FilterModel<StringIdFilterPatch, StringIdFilterCriteria> {
  final String? _idValue;

  StringIdFilterModel({required String? idValue}) : _idValue = idValue;

  @override
  FilterModelStructure defineFilterModelStructure() {
    return FilterModelStructure(
      criteriaStructure: FilterCriteriaStructure(
        plainCriterionDefs: [
          PlainFilterCriterionDef<String>(criterionBaseName: 'id'),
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
  OptValueWrap? extractPatchValueForOptTildeCriterion({
    required String optTildeCriterionName,
    required String optCriterionBaseName,
    required Object? parentOptTildeCriterionValue,
    required OptSelectionMode optSelectionMode,
    required XData? optTildeCriterionXData,
    required StringIdFilterPatch filterPatch,
  }) {
    return null;
  }

  @override
  Map<String, PlainValueWrap?>? extractPatchValuesForPlainTildeCriteria({
    required StringIdFilterPatch filterPatch,
  }) {
    return {
      "id$tildeSymbol": PlainValueWrap.of(filterPatch.idValue),
    };
  }

  @override
  OptValueWrap? specifyDefaultValueForOptTildeCriterion({
    required String optTildeCriterionName,
    required String optCriterionBaseName,
    required Object? parentOptTildeCriterionValue,
    required XData? optTildeCriterionXData,
    required OptSelectionMode optSelectionMode,
  }) {
    return null;
  }

  @override
  Map<String, dynamic>? specifyDefaultValuesForPlainTildeCriteria() {
    return {
      "id$tildeSymbol": _idValue,
    };
  }

  @override
  StringIdFilterCriteria createNewFilterCriteria({
    required Map<String, dynamic> tildeCriteriaMap,
  }) {
    return StringIdFilterCriteria(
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
