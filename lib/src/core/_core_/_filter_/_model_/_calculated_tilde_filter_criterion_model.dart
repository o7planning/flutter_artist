part of '../../core.dart';

class CalculatedTildeFilterCriterionModel<V>
    extends TildeFilterCriterionModel<V> {
  final V Function() calculate;

  CalculatedTildeFilterCriterionModel({
    required super.tildeCriterionName,
    super.patchTildeCriterionName,
    required super.criterionName,
    required super.tildeSuffix,
    required this.calculate,
  });
}
