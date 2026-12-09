part of '../core.dart';

class FilterCriteriaStructure {
  final List<PlainFilterCriterionDef> plainCriterionDefs;
  final List<OptFilterCriterionDef> optCriterionDefs;

  const FilterCriteriaStructure({
    required this.plainCriterionDefs,
    this.optCriterionDefs = const [],
  });

  List<OptFilterCriterionDef> get allRootOptCriterionDefs =>
      [
        ...optCriterionDefs,
      ];

  void _printDebug() {
    print("------------------------------------------------------------------");
    for (PlainFilterCriterionDef criterionDef in plainCriterionDefs) {
      criterionDef._printDebugTildeSuffixesCascade();
    }
    for (OptFilterCriterionDef rootOptDef in optCriterionDefs) {
      rootOptDef._printDebugTildeSuffixesCascade();
    }
    print("------------------------------------------------------------------");
  }
}
