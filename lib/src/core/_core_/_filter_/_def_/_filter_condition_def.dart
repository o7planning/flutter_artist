part of '../../core.dart';

///
/// [FilterSimpleConditionDef], [FilterConditionGroupDef].
///
abstract interface class FilterConditionDef {
  FilterModelStructure get structure;

  FilterConditionDef? get group;

  List<FilterConditionDef> get conditionDefs;

  factory FilterConditionDef.simple({
    required String tildeCriterionName,
    required FilterOperator operator,
    List<FilterOperator>? supportedOperators,
    EmptyConditionPolicy emptyPolicy = EmptyConditionPolicy.omit,
    bool treatEmptyAsNull = true,
  }) {
    return FilterSimpleConditionDef._(
      tildeCriterionName: tildeCriterionName,
      operator: operator,
      supportedOperators: supportedOperators,
      emptyPolicy: emptyPolicy,
      treatEmptyAsNull: treatEmptyAsNull,
    );
  }

  factory FilterConditionDef.group({
    required String groupName,
    required FilterConnector connector,
    required List<FilterConditionDef> conditionDefs,
  }) {
    return FilterConditionGroupDef._(
      groupName: groupName,
      connector: connector,
      conditionDefs: conditionDefs,
    );
  }
}

class FilterSimpleConditionDef implements FilterConditionDef {
  late final FilterModelStructure _structure;

  @override
  FilterModelStructure get structure => _structure;

  final TildeObj _tildeObj;
  final FilterOperator operator;
  late final List<FilterOperator> _supportedOperators;
  final EmptyConditionPolicy emptyPolicy;
  final bool treatEmptyAsNull;

  //
  String get criterionName => _tildeObj.criterionName;

  String get tildeCriterionName => _tildeObj.tildeCriterionName;

  String get afterTildeSuffix => _tildeObj.afterTildeSuffix;

  String get tildeSuffix => _tildeObj.tildeSuffix;

  late final FilterConditionGroupDef? __group;
  late final FilterCriterionDef criterionDef;

  @override
  FilterConditionDef? get group => __group;

  @override
  List<FilterConditionDef> get conditionDefs => [];

  FilterSimpleConditionDef._({
    required String tildeCriterionName,
    required this.operator,
    List<FilterOperator>? supportedOperators,
    this.emptyPolicy = EmptyConditionPolicy.omit,
    this.treatEmptyAsNull = true,
  }) : _tildeObj = TildeObj.parse(tildeCriterionName: tildeCriterionName) {
    _supportedOperators = supportedOperators == null
        ? [operator]
        : {...supportedOperators, operator}.toList();

    // Static Guard 1: Unary operators take no operand value, so non-default
    // empty policies are contradictory.
    if (operator.isUnary && emptyPolicy != EmptyConditionPolicy.omit) {
      throw FilterConditionInvalidEmptyPolicyError(
        tildeCriterionName: tildeCriterionName,
        operator: operator,
        emptyPolicy: emptyPolicy,
        reason:
            "Unary operator '${operator.text}' does not accept an operand value "
            "and cannot be combined with '${emptyPolicy.name}'.",
      );
    }

    // Static Guard 2: Collection operators (in / notIn) cannot emit empty
    // collections (e.g., `IN ()`), so `treatEmptyAsNull` must remain true.
    if (operator.isCollection && !treatEmptyAsNull) {
      throw FilterConditionInvalidEmptyPolicyError(
        tildeCriterionName: tildeCriterionName,
        operator: operator,
        emptyPolicy: emptyPolicy,
        reason:
            "Collection operator '${operator.text}' requires 'treatEmptyAsNull: true' "
            "to prevent invalid empty collection predicates.",
      );
    }

    // Static Guard 3: Range operators (between / notBetween) cannot emit empty
    // bounds, so `treatEmptyAsNull` must remain true.
    if (operator.isRange && !treatEmptyAsNull) {
      throw FilterConditionInvalidEmptyPolicyError(
        tildeCriterionName: tildeCriterionName,
        operator: operator,
        emptyPolicy: emptyPolicy,
        reason:
            "Range operator '${operator.text}' requires 'treatEmptyAsNull: true' "
            "to prevent invalid empty range predicates.",
      );
    }
  }
}

class FilterConditionGroupDef implements FilterConditionDef {
  late final FilterModelStructure _structure;

  @override
  FilterModelStructure get structure => _structure;
  final String groupName;
  final FilterConnector connector;

  late final FilterConditionGroupDef? __group;

  @override
  FilterConditionDef? get group => __group;

  @override
  final List<FilterConditionDef> conditionDefs;

  FilterConditionGroupDef._({
    required this.groupName,
    required this.connector,
    required this.conditionDefs,
  }) {
    final Map<String, FilterConditionDef> map = {};
    for (FilterConditionDef def in conditionDefs) {
      if (def is FilterSimpleConditionDef) {
        final nameTilde = def._tildeObj.tildeCriterionName;
        if (map.containsKey(nameTilde)) {
          throw FilterConditionGroupDuplicateTildeError(
            tildeCriterionName: nameTilde,
            groupName: groupName,
          );
        }
        map[nameTilde] = def;
      }
    }
  }
}
