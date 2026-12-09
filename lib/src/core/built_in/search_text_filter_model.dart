part of '__built_in_model.dart';

class SearchTextFilterModel extends FilterModel<SearchTextFilterCriteria> {
  final String? _searchText;

  SearchTextFilterModel({required String? searchText})
      : _searchText = searchText;

  @override
  FilterModelStructure defineFilterModelStructure() {
    return FilterModelStructure(
      criteriaStructure: FilterCriteriaStructure(
        plainCriterionDefs: [
          PlainFilterCriterionDef<String>(criterionBaseName: 'searchText'),
        ],
        optCriterionDefs: [],
      ),
      conditionStructure: FilterConditionStructure(
        connector: FilterConnector.and,
        conditionDefs: [
          FilterConditionDef.simple(
            tildeCriterionName: "searchText$tildeSymbol",
            operator: FilterOperator.containsIgnoreCase,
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
      "searchText$tildeSymbol": _searchText,
    };
  }

  @override
  SearchTextFilterCriteria createNewFilterCriteria({
    required Map<String, dynamic> tildeCriteriaMap,
  }) {
    return SearchTextFilterCriteria(
      searchText: tildeCriteriaMap["searchText$tildeSymbol"],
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
