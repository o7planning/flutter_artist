part of '__built_in_model.dart';

/// Built-in [FilterPatch] carrying a single integer ID criterion.
class IntIdFilterPatch extends FilterPatch {
  final int? idValue;

  IntIdFilterPatch({
    required this.idValue,
    String patchTildeCriterionName = "id~",
  }) {
    setTildeCriterionValue<int>(patchTildeCriterionName, idValue);
  }

  @override
  String toString() {
    return "IntIdFilterPatch($idValue)";
  }
}
