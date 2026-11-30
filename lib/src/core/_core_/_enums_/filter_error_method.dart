part of '_enums.dart';

enum FilterErrorMethod {
  // OLD: specifyDefaultPlainCriterion Values
  specifyDefaultValuesForPlainTildeCriteria,

  // OLD: specifyDefaultValueForOptTildeCriterion
  specifyDefaultValueForOptTildeCriterion,

  // OLD: getPlainCriterionValuesFromFilterPatch
  extractPatchValuesForPlainTildeCriteria,

  // OLD: getManagedOptCriterionValueFromFilterPatch
  extractPatchValueForOptTildeCriterion,
  createNewFilterCriteria,
  performLoadManagedOptTildeCriterionXData,
  //
  unknown;
}
